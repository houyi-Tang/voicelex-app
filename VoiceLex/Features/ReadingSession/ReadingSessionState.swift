import Foundation
import VoiceLexCore

/// PRD §5.4 state machine. `.resolved`/`.ambiguous` were deferred until Task 3/4 landed
/// `DictionaryEntry`/`WordCandidate` — now wired in via Task 7's VoiceLexCore integration.
nonisolated enum ReadingSessionState: Equatable {
    case idle
    case requestingPermission
    case preparingSpeechRecognition
    case listening
    case hearing
    case processing
    case resolved(DictionaryEntry)
    case ambiguous([WordCandidate])
    case recoverableError(AppError)
    case paused

    func statusText(locale: Locale) -> String {
        switch self {
        case .idle:
            return AppLocalization.string("status.idle", locale: locale)
        case .requestingPermission:
            return AppLocalization.string("status.requestingPermission", locale: locale)
        case .preparingSpeechRecognition:
            return AppLocalization.string("status.preparingSpeechRecognition", locale: locale)
        case .listening:
            return AppLocalization.string("status.listening", locale: locale)
        case .hearing:
            return AppLocalization.string("status.hearing", locale: locale)
        case .processing:
            return AppLocalization.string("status.processing", locale: locale)
        case .resolved:
            return AppLocalization.string("status.resolved", locale: locale)
        case .ambiguous:
            return AppLocalization.string("status.ambiguous", locale: locale)
        case .recoverableError(let error):
            return error.localizedDescription(locale: locale)
        case .paused:
            return AppLocalization.string("status.paused", locale: locale)
        }
    }
}
