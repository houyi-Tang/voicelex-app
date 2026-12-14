import Foundation
import VoiceLexCore

struct AIProviderProfile: Equatable, Sendable {
    let provider: AIProvider
    let baseURL: URL
    let model: String
    let capabilities: AIProviderCapabilities

    static func preset(for provider: AIProvider) -> AIProviderProfile? {
        switch provider {
        case .openAI:
            return AIProviderProfile(
                provider: .openAI,
                baseURL: AIConfiguration.default.baseURL,
                model: AIConfiguration.default.model,
                capabilities: [.text, .jsonObject]
            )
        case .deepSeek:
            return AIProviderProfile(
                provider: .deepSeek,
                baseURL: URL(string: "https://api.deepseek.com")!,
                model: "deepseek-v4-flash",
                capabilities: [.text, .jsonObject]
            )
        case .qwen:
            return AIProviderProfile(
                provider: .qwen,
                baseURL: URL(string: "https://dashscope.aliyuncs.com/compatible-mode/v1")!,
                model: "qwen-plus",
                capabilities: [.text, .jsonObject]
            )
        case .kimi:
            return AIProviderProfile(
                provider: .kimi,
                baseURL: URL(string: "https://api.moonshot.ai/v1")!,
                model: "kimi-k3",
                capabilities: [.text, .jsonObject]
            )
        case .anthropic, .customOpenAICompatible:
            return nil
        }
    }

    static func custom(baseURLText: String, model: String) throws -> AIProviderProfile {
        let trimmedURL = baseURLText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL),
              url.scheme?.lowercased() == "https",
              url.host != nil,
              !trimmedModel.isEmpty else {
            throw AIServiceError.invalidConfiguration
        }
        return AIProviderProfile(
            provider: .customOpenAICompatible,
            baseURL: url,
            model: trimmedModel,
            capabilities: [.text]
        )
    }
}
