import Foundation

protocol AudioSessionControlling: Sendable {
    nonisolated func activateForVoiceCapture() throws
    nonisolated func deactivateVoiceCapture() throws
}
