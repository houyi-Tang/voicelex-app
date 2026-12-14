import VoiceLexCore

struct AIProviderFactory {
    private let httpClient: any HTTPClient

    init(httpClient: any HTTPClient = URLSessionHTTPClient()) {
        self.httpClient = httpClient
    }

    func makeProvider(profile: AIProviderProfile) throws -> any AIProviding {
        switch profile.provider {
        case .openAI:
            return OpenAIProvider(httpClient: httpClient)
        case .deepSeek, .qwen, .kimi, .customOpenAICompatible:
            return OpenAICompatibleChatProvider(
                profile: profile,
                httpClient: httpClient
            )
        case .anthropic:
            throw AIServiceError.unsupportedProvider
        }
    }
}
