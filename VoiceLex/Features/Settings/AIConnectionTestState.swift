import Foundation

enum AIConnectionTestState: Equatable {
    case idle
    case testing
    case succeeded
    case failed(UserFacingError)

    func message(locale: Locale) -> String? {
        switch self {
        case .idle:
            nil
        case .testing:
            AppLocalization.string("settings.connection.testing", locale: locale)
        case .succeeded:
            AppLocalization.string("settings.connection.succeeded", locale: locale)
        case .failed(let error):
            error.message(locale: locale)
        }
    }
}
