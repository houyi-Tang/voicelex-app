@preconcurrency import AVFAudio

/// Minimal seam over `AVAudioEngine` so `AudioCaptureService`'s failure paths are testable
/// without real audio hardware (PR #2 retrospective review: the tap-leak-on-failed-start bug
/// was untestable because the engine couldn't be made to fail on demand).
///
/// Requirements are `nonisolated` (PR #7 round-3 review, P2): the project's
/// `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` setting would otherwise infer this protocol
/// (and any conformance) as `@MainActor`, but every call site is `AudioCaptureService` — its
/// own actor — calling synchronously, not hopping to the main actor. Serialization is already
/// guaranteed by that actor, not by this seam.
protocol AudioEngineControlling: Sendable {
    /// The input node's native output format for bus 0.
    nonisolated func inputFormat() -> AVAudioFormat
    nonisolated func installTap(bufferSize: AVAudioFrameCount, format: AVAudioFormat?, block: @escaping AVAudioNodeTapBlock)
    nonisolated func removeTap()
    nonisolated func prepare()
    nonisolated func start() throws
    nonisolated func stop()
}
