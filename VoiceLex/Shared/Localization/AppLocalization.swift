import Foundation
import VoiceLexCore

/// Explicitly `nonisolated` for the same reason as `AppLogger`: this project defaults new
/// types to @MainActor (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`), but `AppError`'s
/// `LocalizedError` conformance is `nonisolated` and errors cross actor boundaries (audio,
/// speech, and networking code all throw them). The type holds no mutable state — it only
/// performs `Bundle` lookups — so it is inherently safe to call from any isolation domain.
nonisolated enum AppLocalization {
    static func string(
        _ key: String,
        locale: Locale
    ) -> String {
        localizationBundle(for: locale).localizedString(
            forKey: key,
            value: key,
            table: "Localizable"
        )
    }

    static func formatted(
        _ key: String,
        locale: Locale,
        arguments: CVarArg...
    ) -> String {
        String(
            format: string(key, locale: locale),
            locale: locale,
            arguments: arguments
        )
    }

    private static func localizationBundle(for locale: Locale) -> Bundle {
        let availableLocalizations = Bundle.main.localizations.filter { $0 != "Base" }
        let preferredLocalization = Bundle.preferredLocalizations(
            from: availableLocalizations,
            forPreferences: [locale.identifier]
        ).first

        guard let preferredLocalization,
              let path = Bundle.main.path(
                forResource: preferredLocalization,
                ofType: "lproj"
              ),
              let bundle = Bundle(path: path) else {
            return .main
        }
        return bundle
    }

    static func providerName(_ provider: AIProvider, locale: Locale) -> String {
        switch provider {
        case .customOpenAICompatible:
            string("provider.custom", locale: locale)
        default:
            provider.displayName
        }
    }

    static func aiError(_ error: AIServiceError, locale: Locale) -> String {
        switch error {
        case .noCredential:
            string("error.ai.noCredential", locale: locale)
        case .invalidCredential:
            string("error.ai.invalidCredential", locale: locale)
        case .rateLimited:
            string("error.ai.rateLimited", locale: locale)
        case .quotaExceeded:
            string("error.ai.quotaExceeded", locale: locale)
        case .networkUnavailable:
            string("error.ai.networkUnavailable", locale: locale)
        case .timeout:
            string("error.ai.timeout", locale: locale)
        case .malformedResponse:
            string("error.ai.malformedResponse", locale: locale)
        case .modelUnavailable:
            string("error.ai.modelUnavailable", locale: locale)
        case .providerRejected:
            string("error.ai.providerRejected", locale: locale)
        case .invalidConfiguration:
            string("error.ai.invalidConfiguration", locale: locale)
        case .responseTooLarge:
            string("error.ai.responseTooLarge", locale: locale)
        case .unsupportedProvider:
            string("error.ai.unsupportedProvider", locale: locale)
        case .dailyLimitReached:
            string("error.ai.dailyLimitReached", locale: locale)
        }
    }
}
