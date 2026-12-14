import Foundation

public struct WordCandidate: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public let word: String
    public let normalizedWord: String
    public let source: CandidateSource
    public let componentScores: CandidateScoreBreakdown
    public let finalScore: Double

    public init(
        id: UUID = UUID(),
        word: String,
        normalizedWord: String,
        source: CandidateSource,
        componentScores: CandidateScoreBreakdown,
        finalScore: Double
    ) {
        self.id = id
        self.word = word
        self.normalizedWord = normalizedWord
        self.source = source
        self.componentScores = componentScores
        self.finalScore = finalScore.clampedScore
    }
}
