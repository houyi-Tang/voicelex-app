public struct AIWordCandidate: Codable, Equatable, Sendable {
    public let word: String
    public let score: Double

    public init(word: String, score: Double) {
        self.word = word
        self.score = score.clampedScore
    }
}
