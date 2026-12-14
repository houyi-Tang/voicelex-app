@preconcurrency import AVFAudio

final class SystemAudioSession: AudioSessionControlling, @unchecked Sendable {
    private nonisolated let session = AVAudioSession.sharedInstance()

    nonisolated init() {}

    nonisolated func activateForVoiceCapture() throws {
        try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    nonisolated func deactivateVoiceCapture() throws {
        try session.setActive(false, options: .notifyOthersOnDeactivation)
    }
}
