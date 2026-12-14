@preconcurrency import AVFAudio

/// Bounded FIFO of recent audio buffers, kept while the user is *not* speaking so the first
/// syllable isn't clipped: when VAD fires `.speechStarted` (which needs 120–200ms of voiced
/// audio to trigger), the buffered lead-in is flushed into the recognizer ahead of the live
/// stream. Bounded to `maximumMilliseconds` so idle listening never accumulates unbounded
/// audio in memory (PRD §6.3 "前置缓冲: 200-300 ms"; PR #2 retrospective review, P2 — the
/// previous behavior streamed *all* idle silence straight into the recognizer instead).
///
/// Trims at frame granularity, not whole-buffer granularity (PR #7 round-2 review, P2): with
/// a 4096-frame tap at a common 48kHz input, each buffer is ~85ms, so dropping whole buffers
/// once the cap is exceeded could leave as little as ~170ms buffered — under PRD's 200-300ms
/// target — right after a drop. Trimming the oldest buffer's *front* instead keeps the total
/// pinned at (not oscillating below) the configured window.
nonisolated struct PreRollAudioBuffer {
    let maximumMilliseconds: Int
    private var buffers: [AVAudioPCMBuffer] = []
    private var totalFrames: AVAudioFrameCount = 0
    private var sampleRate: Double?

    init(maximumMilliseconds: Int) {
        self.maximumMilliseconds = maximumMilliseconds
    }

    mutating func append(_ buffer: AVAudioPCMBuffer) {
        if sampleRate == nil {
            sampleRate = buffer.format.sampleRate
        }
        guard let maxFrames = maximumFrames else {
            buffers.append(buffer)
            totalFrames += buffer.frameLength
            return
        }

        guard buffer.frameLength < maxFrames else {
            // A single buffer alone fills (or exceeds) the whole window — keep just its
            // trailing portion instead of dropping it entirely.
            buffers = [Self.trimmedToTrailing(buffer, keepingFrames: maxFrames) ?? buffer]
            totalFrames = min(buffer.frameLength, maxFrames)
            return
        }

        buffers.append(buffer)
        totalFrames += buffer.frameLength

        while totalFrames > maxFrames, let oldest = buffers.first {
            let overshoot = totalFrames - maxFrames
            if overshoot >= oldest.frameLength {
                buffers.removeFirst()
                totalFrames -= oldest.frameLength
            } else if let trimmed = Self.trimmedToTrailing(oldest, keepingFrames: oldest.frameLength - overshoot) {
                buffers[0] = trimmed
                totalFrames -= overshoot
                break
            } else {
                // Unreadable/degenerate buffer layout — fall back to a whole-buffer drop rather
                // than looping forever. This is now genuinely exceptional: `trimmedToTrailing`
                // handles every PCM format via the raw buffer list, so it no longer fails just
                // because the device negotiated a non-Float32 format.
                buffers.removeFirst()
                totalFrames -= oldest.frameLength
            }
        }
    }

    /// Returns the buffered lead-in in arrival order and empties the buffer.
    mutating func drain() -> [AVAudioPCMBuffer] {
        let drained = buffers
        removeAll()
        return drained
    }

    mutating func removeAll() {
        buffers = []
        totalFrames = 0
        // Reset, not just the buffers: this instance is reused across interruptions/restarts
        // (PR #7 round-3 review, P2). Without this, a format change (e.g. a different route's
        // sample rate) after a clear would still compute `maximumFrames`/`bufferedMilliseconds`
        // against the stale rate, silently changing the effective window size.
        sampleRate = nil
    }

    var bufferedMilliseconds: Double {
        guard let sampleRate, sampleRate > 0 else { return 0 }
        return 1000.0 * Double(totalFrames) / sampleRate
    }

    private var maximumFrames: AVAudioFrameCount? {
        guard let sampleRate else { return nil }
        return AVAudioFrameCount(Double(maximumMilliseconds) / 1000.0 * sampleRate)
    }

    /// Copies the trailing `framesToKeep` frames into a new buffer, leaving `buffer` untouched.
    ///
    /// Operates on the raw `AudioBufferList` rather than `floatChannelData` so every PCM format
    /// the capture converter can negotiate is handled. This matters on device: Task 12 established
    /// that SpeechAnalyzer negotiates **Int16**, whose `floatChannelData` is `nil` — so the
    /// previous Float32-only version returned `nil` for every real device buffer and silently fell
    /// back to dropping whole buffers, defeating the frame-granularity trimming this type exists
    /// to provide (PR #7 round-2 review). `mBytesPerFrame` is the per-`AudioBuffer` frame stride
    /// for both interleaved and non-interleaved layouts, so one formula covers both.
    private static func trimmedToTrailing(_ buffer: AVAudioPCMBuffer, keepingFrames framesToKeep: AVAudioFrameCount) -> AVAudioPCMBuffer? {
        guard framesToKeep > 0, framesToKeep < buffer.frameLength else { return buffer }

        let format = buffer.format
        let bytesPerFrame = Int(format.streamDescription.pointee.mBytesPerFrame)
        guard bytesPerFrame > 0 else { return nil }
        guard let trimmed = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: framesToKeep) else { return nil }
        trimmed.frameLength = framesToKeep

        let source = UnsafeMutableAudioBufferListPointer(
            UnsafeMutablePointer(mutating: buffer.audioBufferList)
        )
        let destination = UnsafeMutableAudioBufferListPointer(trimmed.mutableAudioBufferList)
        guard source.count == destination.count else { return nil }

        let droppedBytes = Int(buffer.frameLength - framesToKeep) * bytesPerFrame
        let keptBytes = Int(framesToKeep) * bytesPerFrame

        for index in 0..<source.count {
            guard let sourceData = source[index].mData,
                  let destinationData = destination[index].mData,
                  droppedBytes + keptBytes <= Int(source[index].mDataByteSize),
                  keptBytes <= Int(destination[index].mDataByteSize) else {
                return nil
            }
            destinationData.copyMemory(from: sourceData.advanced(by: droppedBytes), byteCount: keptBytes)
        }
        return trimmed
    }
}
