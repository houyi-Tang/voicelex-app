public struct CandidateScoreBreakdown: Equatable, Codable, Sendable {
    public let speechConfidence: Double
    public let dictionaryValidity: Double
    public let phoneticSimilarity: Double
    public let spellingSimilarity: Double
    public let pageContextScore: Double
    public let commonWordFrequency: Double
    public let userHistoryScore: Double

    public init(
        speechConfidence: Double = 0,
        dictionaryValidity: Double = 0,
        phoneticSimilarity: Double = 0,
        spellingSimilarity: Double = 0,
        pageContextScore: Double = 0,
        commonWordFrequency: Double = 0,
        userHistoryScore: Double = 0
    ) {
        self.speechConfidence = speechConfidence.clampedScore
        self.dictionaryValidity = dictionaryValidity.clampedScore
        self.phoneticSimilarity = phoneticSimilarity.clampedScore
        self.spellingSimilarity = spellingSimilarity.clampedScore
        self.pageContextScore = pageContextScore.clampedScore
        self.commonWordFrequency = commonWordFrequency.clampedScore
        self.userHistoryScore = userHistoryScore.clampedScore
    }
}
