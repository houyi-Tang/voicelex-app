@preconcurrency import AVFAudio
import XCTest
@testable import VoiceLex

final class PreRollAudioBufferTests: XCTestCase {
    private func makeBuffer(milliseconds: Double, sampleRate: Double = 16000, value: Float = 0.1) -> AVAudioPCMBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let frames = AVAudioFrameCount(sampleRate * milliseconds / 1000)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let samples = buffer.floatChannelData![0]
        for i in 0..<Int(frames) { samples[i] = value }
        return buffer
    }

    /// Int16 is what SpeechAnalyzer actually negotiates on device (Task 12 / PR #12), so the
    /// trimming path has to work for it — `floatChannelData` is `nil` for these buffers.
    private func makeInt16Buffer(
        milliseconds: Double,
        sampleRate: Double = 16000,
        value: Int16 = 1000
    ) -> AVAudioPCMBuffer {
        let format = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: sampleRate,
            channels: 1,
            interleaved: false
        )!
        let frames = AVAudioFrameCount(sampleRate * milliseconds / 1000)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let samples = buffer.int16ChannelData![0]
        for i in 0..<Int(frames) { samples[i] = value }
        return buffer
    }

    // PR #7 round-2 review, P2: whole-buffer-granularity dropping could leave the buffer well
    // under the configured window right after a drop (e.g. ~170ms against a 250ms target with
    // ~85ms buffers). Frame-accurate trimming should keep it pinned near the ceiling instead.
    func testStaysNearConfiguredWindowAfterManySmallBuffers() {
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)
        for _ in 0..<20 {
            preRoll.append(makeBuffer(milliseconds: 20))
        }

        XCTAssertLessThanOrEqual(preRoll.bufferedMilliseconds, 250)
        XCTAssertGreaterThan(
            preRoll.bufferedMilliseconds, 240,
            "Frame-accurate trimming should stay pinned near the window, not oscillate well below it"
        )
    }

    func testDrainReturnsBuffersInArrivalOrder() {
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)
        let first = makeBuffer(milliseconds: 20, value: 0.1)
        let second = makeBuffer(milliseconds: 20, value: 0.2)
        preRoll.append(first)
        preRoll.append(second)

        let drained = preRoll.drain()

        XCTAssertEqual(drained.count, 2)
        XCTAssertEqual(drained[0].floatChannelData![0][0], 0.1)
        XCTAssertEqual(drained[1].floatChannelData![0][0], 0.2)
    }

    func testDrainEmptiesTheBuffer() {
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)
        preRoll.append(makeBuffer(milliseconds: 20))

        _ = preRoll.drain()

        XCTAssertEqual(preRoll.bufferedMilliseconds, 0)
        XCTAssertTrue(preRoll.drain().isEmpty)
    }

    func testRemoveAllClearsBufferedAudio() {
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)
        preRoll.append(makeBuffer(milliseconds: 20))

        preRoll.removeAll()

        XCTAssertEqual(preRoll.bufferedMilliseconds, 0)
    }

    // PR #7 round-3 review, P2: `removeAll()` used to leave the stale `sampleRate` in place.
    // Reused across an interruption/route change, a later append at a *different* rate then
    // computed `maximumFrames`/`bufferedMilliseconds` against the old rate — e.g. an 8kHz 400ms
    // buffer (3200 frames) reported as 200ms against a stale 16kHz rate instead of the correct
    // 400ms, silently letting the buffered window exceed its configured ceiling.
    func testRemoveAllResetsSampleRateSoALaterDifferentRateIsNotMisreported() {
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)
        preRoll.append(makeBuffer(milliseconds: 20, sampleRate: 16000))
        preRoll.removeAll()

        preRoll.append(makeBuffer(milliseconds: 400, sampleRate: 8000))

        XCTAssertLessThanOrEqual(
            preRoll.bufferedMilliseconds, 250,
            "A stale sample rate from before removeAll() must not let the window exceed its configured ceiling"
        )
    }

    func testOversizedSingleBufferIsTrimmedNotDroppedEntirely() {
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)

        preRoll.append(makeBuffer(milliseconds: 400))

        XCTAssertGreaterThan(preRoll.bufferedMilliseconds, 0, "An oversized single buffer should be trimmed, not dropped entirely")
        XCTAssertLessThanOrEqual(preRoll.bufferedMilliseconds, 250)

        let drained = preRoll.drain()
        XCTAssertEqual(drained.count, 1)
    }

    func testOversizedBufferKeepsItsTrailingPortion() {
        // A 400ms buffer trimmed to a 250ms window should keep the *last* 250ms, not the
        // first — confirms trimming drops from the front, not the back.
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)
        let format = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
        let frames = AVAudioFrameCount(16000 * 0.4)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let samples = buffer.floatChannelData![0]
        for i in 0..<Int(frames) {
            // First half tagged 0, second half tagged 1.
            samples[i] = i < Int(frames) / 2 ? 0 : 1
        }

        preRoll.append(buffer)
        let drained = preRoll.drain()

        guard let result = drained.first else {
            return XCTFail("Expected one trimmed buffer")
        }
        let lastSampleIndex = Int(result.frameLength) - 1
        XCTAssertEqual(
            result.floatChannelData?[0][lastSampleIndex], 1,
            "Trimming must keep the buffer's most recent (trailing) audio, i.e. drop from the front"
        )
    }

    // Device regression: SpeechAnalyzer negotiates Int16 (Task 12 / PR #12), whose
    // `floatChannelData` is nil. The Float32-only trimming returned nil for every real device
    // buffer, so `append` silently fell back to dropping whole buffers — defeating PR #7's
    // frame-granularity fix on the exact format the app actually runs on.
    func testInt16BuffersStayNearConfiguredWindowInsteadOfFallingBackToWholeBufferDrops() {
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)
        for _ in 0..<20 {
            preRoll.append(makeInt16Buffer(milliseconds: 20))
        }

        XCTAssertLessThanOrEqual(preRoll.bufferedMilliseconds, 250)
        XCTAssertGreaterThan(
            preRoll.bufferedMilliseconds, 240,
            "Int16 buffers must be trimmed frame-accurately, not dropped whole"
        )
    }

    func testOversizedInt16BufferKeepsItsTrailingPortionWithCorrectSamples() {
        var preRoll = PreRollAudioBuffer(maximumMilliseconds: 250)
        let format = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16000,
            channels: 1,
            interleaved: false
        )!
        let frames = AVAudioFrameCount(16000 * 0.4)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let samples = buffer.int16ChannelData![0]
        for i in 0..<Int(frames) {
            // First half tagged 0, second half tagged 7777.
            samples[i] = i < Int(frames) / 2 ? 0 : 7777
        }

        preRoll.append(buffer)
        let drained = preRoll.drain()

        guard let result = drained.first else {
            return XCTFail("Expected one trimmed Int16 buffer")
        }
        let samplesOut = try? XCTUnwrap(result.int16ChannelData?[0])
        guard let samplesOut else { return XCTFail("Trimmed Int16 buffer has no int16ChannelData") }

        XCTAssertLessThan(
            result.frameLength, frames,
            "An oversized Int16 buffer must actually be trimmed, not passed through whole"
        )
        XCTAssertEqual(
            samplesOut[Int(result.frameLength) - 1], 7777,
            "Int16 trimming must keep the trailing audio and copy samples correctly"
        )

        // Pin the exact byte offset: 6400 frames trimmed to a 4000-frame window drops the first
        // 2400, so the original half-way tag change at frame 3200 must land at kept index 800.
        // An off-by-one (or a wrong bytes-per-frame) would shift this boundary.
        let droppedFrames = Int(frames - result.frameLength)
        let tagChangeIndex = Int(frames) / 2 - droppedFrames
        XCTAssertEqual(samplesOut[tagChangeIndex - 1], 0, "Sample just before the tag change must still be first-half audio")
        XCTAssertEqual(samplesOut[tagChangeIndex], 7777, "Tag change must land exactly at the expected kept index")
    }
}
