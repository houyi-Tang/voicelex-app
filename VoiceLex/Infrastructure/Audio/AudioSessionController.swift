@preconcurrency import AVFAudio
import Foundation

actor AudioSessionController {
    private let session: any AudioSessionControlling

    init(session: any AudioSessionControlling = SystemAudioSession()) {
        self.session = session
    }

    func activate() throws {
        do {
            try session.activateForVoiceCapture()
        } catch {
            throw AppError.audioSessionFailure(String(describing: error))
        }
    }

    func deactivate() {
        try? session.deactivateVoiceCapture()
    }
}
