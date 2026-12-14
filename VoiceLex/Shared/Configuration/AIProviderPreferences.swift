import Foundation
import VoiceLexCore

struct AIProviderPreferences {
    static func selectedProvider(in preferences: UserDefaults) -> AIProvider {
        guard let rawValue = preferences.string(forKey: AISettingsKeys.selectedProvider),
              let provider = AIProvider(rawValue: rawValue),
              AIProvider.selectableCases.contains(provider) else {
            return .openAI
        }
        return provider
    }

    static func profile(
        for provider: AIProvider,
        in preferences: UserDefaults
    ) throws -> AIProviderProfile {
        if let preset = AIProviderProfile.preset(for: provider) {
            return preset
        }
        guard provider == .customOpenAICompatible else {
            throw AIServiceError.providerRejected
        }
        return try AIProviderProfile.custom(
            baseURLText: preferences.string(forKey: AISettingsKeys.customBaseURL) ?? "",
            model: preferences.string(forKey: AISettingsKeys.customModel) ?? ""
        )
    }
}
