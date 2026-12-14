public enum ResolutionDecision: Equatable, Codable, Sendable {
    case autoAccept(WordCandidate)
    case showCandidates([WordCandidate])
    case needsAI([WordCandidate])
    case retry
}
