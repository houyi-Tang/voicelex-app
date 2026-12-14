public struct AIContextExplanationRequest: Codable, Equatable, Sendable {
    public let word: String
    public let sentence: String
    public let targetLanguage: String
    public let maximumWords: Int

    public init(
        word: String,
        sentence: String,
        targetLanguage: String = "zh-Hans",
        maximumWords: Int = 60
    ) {
        self.word = word
        self.sentence = sentence
        self.targetLanguage = targetLanguage
        self.maximumWords = min(max(maximumWords, 10), 120)
    }
}
