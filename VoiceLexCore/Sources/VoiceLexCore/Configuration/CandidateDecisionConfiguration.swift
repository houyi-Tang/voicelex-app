public struct CandidateDecisionConfiguration: Equatable, Codable, Sendable {
    public let autoAcceptThreshold: Double
    public let minimumMargin: Double
    public let pageContextAcceptThreshold: Double
    public let aiEscalationThreshold: Double

    public init(
        autoAcceptThreshold: Double = 0.82,
        minimumMargin: Double = 0.15,
        pageContextAcceptThreshold: Double = 0.70,
        aiEscalationThreshold: Double = 0.50
    ) {
        self.autoAcceptThreshold = autoAcceptThreshold
        self.minimumMargin = minimumMargin
        self.pageContextAcceptThreshold = pageContextAcceptThreshold
        self.aiEscalationThreshold = aiEscalationThreshold
    }

    public static let `default` = CandidateDecisionConfiguration()
}
