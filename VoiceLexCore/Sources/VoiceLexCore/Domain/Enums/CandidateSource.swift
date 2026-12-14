public enum CandidateSource: String, Codable, Sendable {
    case exactTranscript
    case alternateTranscript
    case spellingParser
    case pageContext
    case editDistance
    case phoneticMatch
    case recentHistory
    case ai
}
