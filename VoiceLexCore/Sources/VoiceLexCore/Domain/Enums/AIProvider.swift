public enum AIProvider: String, Codable, CaseIterable, Sendable {
    case openAI
    case deepSeek
    case qwen
    case kimi
    case anthropic
    case customOpenAICompatible

    public static let selectableCases: [AIProvider] = [
        .openAI,
        .deepSeek,
        .qwen,
        .kimi,
        .customOpenAICompatible
    ]

    public var displayName: String {
        switch self {
        case .openAI: "OpenAI"
        case .deepSeek: "DeepSeek"
        case .qwen: "Qwen"
        case .kimi: "Kimi"
        case .anthropic: "Anthropic"
        case .customOpenAICompatible: "Custom"
        }
    }
}
