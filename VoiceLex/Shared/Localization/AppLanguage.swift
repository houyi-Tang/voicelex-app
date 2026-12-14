import Foundation

nonisolated enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case english
    case simplifiedChinese

    static let storageKey = "app.language"

    var id: String { rawValue }

    var locale: Locale {
        switch self {
        case .system:
            .autoupdatingCurrent
        case .english:
            Locale(identifier: "en")
        case .simplifiedChinese:
            Locale(identifier: "zh-Hans")
        }
    }

    /// "System Default" is described relative to the current interface language, so it uses
    /// the ambient `locale`. "English"/"简体中文" are proper names for a language and must
    /// always show in that language's own autonym regardless of what's currently selected —
    /// otherwise a user who can't read the current language can't find their own in the list.
    func displayName(locale: Locale) -> String {
        switch self {
        case .system:
            AppLocalization.string("language.system", locale: locale)
        case .english:
            AppLocalization.string("language.english", locale: self.locale)
        case .simplifiedChinese:
            AppLocalization.string("language.simplifiedChinese", locale: self.locale)
        }
    }
}
