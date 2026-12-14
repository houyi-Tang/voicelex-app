public struct AIWordResolutionRequest: Codable, Equatable, Sendable {
    public let mode: InputMode
    public let transcript: String
    public let candidates: [AIWordCandidate]
    public let contextSentence: String?
    public let targetLanguage: String

    public init(
        mode: InputMode,
        transcript: String,
        candidates: [AIWordCandidate],
        contextSentence: String? = nil,
        targetLanguage: String = "zh-Hans"
    ) {
        self.mode = mode
        self.transcript = transcript
        self.candidates = candidates
        self.contextSentence = contextSentence
        self.targetLanguage = targetLanguage
    }
}
