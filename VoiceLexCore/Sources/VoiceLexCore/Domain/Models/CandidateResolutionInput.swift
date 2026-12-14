public struct CandidateResolutionInput: Equatable, Codable, Sendable {
    public let transcript: String
    public let alternateTranscripts: [String]
    public let speechConfidence: Double
    public let intent: InputIntent
    public let mode: InputMode
    public let pageWords: [String]
    public let recentWords: [String]
    public let maxCandidates: Int

    public init(
        transcript: String,
        alternateTranscripts: [String] = [],
        speechConfidence: Double = 1,
        intent: InputIntent,
        mode: InputMode = .auto,
        pageWords: [String] = [],
        recentWords: [String] = [],
        maxCandidates: Int = 3
    ) {
        self.transcript = transcript
        self.alternateTranscripts = alternateTranscripts
        self.speechConfidence = speechConfidence.clampedScore
        self.intent = intent
        self.mode = mode
        self.pageWords = pageWords
        self.recentWords = recentWords
        self.maxCandidates = maxCandidates
    }
}
