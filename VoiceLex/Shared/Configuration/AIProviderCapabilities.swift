struct AIProviderCapabilities: OptionSet, Sendable {
    let rawValue: Int

    static let text = AIProviderCapabilities(rawValue: 1 << 0)
    static let jsonObject = AIProviderCapabilities(rawValue: 1 << 1)
    static let audio = AIProviderCapabilities(rawValue: 1 << 2)
    static let vision = AIProviderCapabilities(rawValue: 1 << 3)
}
