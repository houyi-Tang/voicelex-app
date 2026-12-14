import VoiceLexCore

protocol AIProviding: Sendable {
    var provider: AIProvider { get }

    func validateCredential(_ apiKey: String) async throws
    func resolveWord(
        _ request: AIWordResolutionRequest,
        apiKey: String
    ) async throws -> AIWordResolutionResponse
    func explainInContext(
        _ request: AIContextExplanationRequest,
        apiKey: String
    ) async throws -> AIContextExplanation
}
