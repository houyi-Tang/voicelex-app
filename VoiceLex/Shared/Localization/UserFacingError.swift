import Foundation
import VoiceLexCore

nonisolated enum UserFacingError: Equatable {
    case app(AppError)
    case ai(AIServiceError)
    case aiRescueFailed
    case aiSettingsUpdateFailed

    func message(locale: Locale) -> String {
        switch self {
        case .app(let error):
            error.localizedDescription(locale: locale)
        case .ai(let error):
            AppLocalization.aiError(error, locale: locale)
        case .aiRescueFailed:
            AppLocalization.string("error.ai.rescueFailed", locale: locale)
        case .aiSettingsUpdateFailed:
            AppLocalization.string("error.ai.settingsUpdateFailed", locale: locale)
        }
    }

    static func from(_ error: Error, fallback: UserFacingError) -> UserFacingError {
        if let appError = error as? AppError {
            return .app(appError)
        }
        if let aiError = error as? AIServiceError {
            return .ai(aiError)
        }
        return fallback
    }
}
