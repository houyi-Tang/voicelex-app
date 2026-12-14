@preconcurrency import AVFAudio
import Foundation
import os

/// Taps the mic at its native hardware format and converts each buffer to whatever format
/// the speech recognizer asked for (PRD §6.2 "统一采样率转换"), instead of assuming the tap
/// can just be installed directly in the target format.
actor AudioCaptureService {
    private let engine: any AudioEngineControlling
    private var converter: AVAudioConverter?
    private var targetFormat: AVAudioFormat?
    private var bufferHandler: (@Sendable (AVAudioPCMBuffer) -> Void)?
    /// AVAudioEngine allows exactly one tap per bus — installing a second one terminates the
    /// process. Tracked explicitly so a failed `start()` can roll its tap back and `stop()`
    /// is safe to call in any state (PR #2 retrospective review, P1).
    private var isTapInstalled = false

    init(engine: any AudioEngineControlling = SystemAudioEngine()) {
        self.engine = engine
    }

    func start(targetFormat: AVAudioFormat, bufferHandler: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws {
        // Defensive, not just tidy: PR #7 round-2 review found a reachable path where a
        // caller retries start() while a previous session's tap is still installed (a
        // recognizer-side restart failure that didn't also tear down capture). Rather than
        // rely on every call site remembering to stop() first, make start() itself safe to
        // call from an already-started state.
        if isTapInstalled {
            stop()
        }

        self.targetFormat = targetFormat
        self.bufferHandler = bufferHandler

        let nativeFormat = engine.inputFormat()
        converter = AVAudioConverter(from: nativeFormat, to: targetFormat)

        engine.installTap(bufferSize: 4096, format: nativeFormat) { [weak self] buffer, _ in
            guard let self else { return }
            Task { await self.handle(buffer: buffer) }
        }
        isTapInstalled = true

        engine.prepare()
        do {
            try engine.start()
        } catch {
            // Transactional rollback: leaving the tap installed here meant the retry path
            // (recoverableError → startSession → start) called installTap on an
            // already-tapped bus, which AVAudioEngine terminates the process for.
            stop()
            throw AppError.audioEngineFailure(String(describing: error))
        }
    }

    func stop() {
        if isTapInstalled {
            engine.removeTap()
            isTapInstalled = false
        }
        engine.stop()
        converter = nil
        bufferHandler = nil
        targetFormat = nil
    }

    private func handle(buffer: AVAudioPCMBuffer) {
        guard let converter, let targetFormat, let bufferHandler else { return }

        let ratio = targetFormat.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 1024
        guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: capacity) else { return }

        var conversionError: NSError?
        let inputProvider = AudioConverterInputProvider(buffer: buffer)
        converter.convert(to: outputBuffer, error: &conversionError) { _, inputStatus in
            guard let inputBuffer = inputProvider.takeBuffer() else {
                inputStatus.pointee = .noDataNow
                return nil
            }
            inputStatus.pointee = .haveData
            return inputBuffer
        }

        if let conversionError {
            AppLogger.audio.error("Audio conversion failed: \(String(describing: conversionError), privacy: .public)")
            return
        }

        bufferHandler(outputBuffer)
    }
}
