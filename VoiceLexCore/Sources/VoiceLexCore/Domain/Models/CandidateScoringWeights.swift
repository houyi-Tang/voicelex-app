public struct CandidateScoringWeights: Equatable, Codable, Sendable {
    public let speechConfidence: Double
    public let dictionaryValidity: Double
    public let phoneticSimilarity: Double
    public let spellingSimilarity: Double
    public let pageContextScore: Double
    public let commonWordFrequency: Double
    public let userHistoryScore: Double

    public init(
        speechConfidence: Double = 0.30,
        dictionaryValidity: Double = 0.20,
        phoneticSimilarity: Double = 0.20,
        spellingSimilarity: Double = 0.10,
        pageContextScore: Double = 0.15,
        commonWordFrequency: Double = 0.03,
        userHistoryScore: Double = 0.02
    ) {
        self.speechConfidence = speechConfidence
        self.dictionaryValidity = dictionaryValidity
        self.phoneticSimilarity = phoneticSimilarity
        self.spellingSimilarity = spellingSimilarity
        self.pageContextScore = pageContextScore
        self.commonWordFrequency = commonWordFrequency
        self.userHistoryScore = userHistoryScore
    }

    public static let `default` = CandidateScoringWeights()

    public static let spellingMode = CandidateScoringWeights(
        speechConfidence: 0.15,
        dictionaryValidity: 0.20,
        phoneticSimilarity: 0.05,
        spellingSimilarity: 0.35,
        pageContextScore: 0.17,
        commonWordFrequency: 0.03,
        userHistoryScore: 0.05
    )
}
