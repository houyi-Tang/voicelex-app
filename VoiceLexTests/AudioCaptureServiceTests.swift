@preconcurrency import AVFAudio
import XCTest
@testable import VoiceLex

/// PR #2 retrospective review, P1: a failed `engine.start()` used to leave the input tap
/// installed, so retrying from the recoverable-error state called `installTap` on an
/// already-tapped bus — which AVAudioEngine terminates the process for.
final class AudioCaptureServiceTests: XCTestCase {
    private var format: AVAudioFormat { AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)! }

    func testConverterInputProviderReturnsItsBufferOnlyOnce() {
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 16)!
        let provider = AudioConverterInputProvider(buffer: buffer)

        XCTAssertTrue(provider.takeBuffer() === buffer)
        XCTAssertNil(provider.takeBuffer())
    }

    func testFailedStartRollsBackTheTap() async {
        let engine = MockAudioEngine()
        engine.shouldFailStart = true
        let service = AudioCaptureService(engine: engine)

        do {
            try await service.start(targetFormat: format) { _ in }
            XCTFail("Expected start() to throw when the engine fails to start")
        } catch {}

        XCTAssertFalse(engine.isTapInstalled, "A failed start() must remove the tap it installed")
    }

    func testRetryAfterFailedStartDoesNotDoubleInstallTap() async throws {
        let engine = MockAudioEngine()
        engine.shouldFailStart = true
        let service = AudioCaptureService(engine: engine)

        try? await service.start(targetFormat: format) { _ in }

        engine.shouldFailStart = false
        try await service.start(targetFormat: format) { _ in }

        XCTAssertEqual(engine.installWhileInstalledCount, 0, "installTap must never run while a tap is already installed")
        XCTAssertTrue(engine.isTapInstalled)
    }

    /// PR #7 round-2 review, P1: the ViewModel had a reachable path where a *successful*
    /// start's tap was left installed (only the recognizer-side restart failed, and the
    /// caller never called `stop()`), then `start()` was called again — hitting `installTap`
    /// on an already-tapped bus. `start()` is now safe to call from an already-started state
    /// regardless of caller discipline, as a second line of defense alongside the ViewModel
    /// fix.
    func testRepeatedStartWithoutStopDoesNotDoubleInstallTap() async throws {
        let engine = MockAudioEngine()
        let service = AudioCaptureService(engine: engine)

        try await service.start(targetFormat: format) { _ in } // succeeds, tap installed
        try await service.start(targetFormat: format) { _ in } // called again without stop()

        XCTAssertEqual(engine.installWhileInstalledCount, 0, "installTap must never run while a tap is already installed")
        XCTAssertGreaterThanOrEqual(engine.removeTapCallCount, 1, "the stale tap should have been torn down before reinstalling")
        XCTAssertTrue(engine.isTapInstalled)
    }

    func testStopIsSafeWhenNothingWasStarted() async {
        let engine = MockAudioEngine()
        let service = AudioCaptureService(engine: engine)

        await service.stop()

        XCTAssertEqual(engine.removeTapCallCount, 0, "stop() must not remove a tap that was never installed")
    }
}

/// Synchronous test double for `AudioEngineControlling`. Lock-guarded rather than an actor
/// because the protocol's methods are synchronous; `@unchecked Sendable` is sound since every
/// mutation goes through the lock.
private nonisolated final class MockAudioEngine: AudioEngineControlling, @unchecked Sendable {
    private let lock = NSLock()
    private var _isTapInstalled = false
    private var _installWhileInstalledCount = 0
    private var _removeTapCallCount = 0
    private var _shouldFailStart = false

    var isTapInstalled: Bool { lock.withLock { _isTapInstalled } }
    var installWhileInstalledCount: Int { lock.withLock { _installWhileInstalledCount } }
    var removeTapCallCount: Int { lock.withLock { _removeTapCallCount } }
    var shouldFailStart: Bool {
        get { lock.withLock { _shouldFailStart } }
        set { lock.withLock { _shouldFailStart = newValue } }
    }

    nonisolated func inputFormat() -> AVAudioFormat {
        AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
    }

    nonisolated func installTap(bufferSize: AVAudioFrameCount, format: AVAudioFormat?, block: @escaping AVAudioNodeTapBlock) {
        lock.withLock {
            if _isTapInstalled { _installWhileInstalledCount += 1 }
            _isTapInstalled = true
        }
    }

    nonisolated func removeTap() {
        lock.withLock {
            _removeTapCallCount += 1
            _isTapInstalled = false
        }
    }

    nonisolated func prepare() {}

    nonisolated func start() throws {
        if shouldFailStart {
            throw AppError.audioEngineFailure("mock engine start failure")
        }
    }

    nonisolated func stop() {}
}
