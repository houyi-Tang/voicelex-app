@preconcurrency import AVFAudio

/// Production `AudioEngineControlling` backed by a real `AVAudioEngine`.
/// `@unchecked Sendable`: all calls come through the `AudioCaptureService` actor, which is the
/// only owner, so access is serialized even though AVAudioEngine itself isn't Sendable.
///
/// `engine` and `init()` are `nonisolated` for the same reason (PR #7 round-3 review, P2): the
/// project's `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` setting would otherwise isolate this
/// type's stored property and implicit initializer to the main actor, even though every access
/// already goes through `AudioCaptureService`'s own serialization. Plain `nonisolated` (not
/// `unsafe`) is enough since the iOS 27 SDK declares `AVAudioEngine` Sendable (Task 40).
final class SystemAudioEngine: AudioEngineControlling, @unchecked Sendable {
    private nonisolated let engine = AVAudioEngine()

    nonisolated init() {}

    nonisolated func inputFormat() -> AVAudioFormat {
        engine.inputNode.outputFormat(forBus: 0)
    }

    nonisolated func installTap(bufferSize: AVAudioFrameCount, format: AVAudioFormat?, block: @escaping AVAudioNodeTapBlock) {
        engine.inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: format, block: block)
    }

    nonisolated func removeTap() {
        engine.inputNode.removeTap(onBus: 0)
    }

    nonisolated func prepare() {
        engine.prepare()
    }

    nonisolated func start() throws {
        try engine.start()
    }

    nonisolated func stop() {
        engine.stop()
    }
}
