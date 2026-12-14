import VoiceLexCore

actor MockAIProvider: AIProviding {
    nonisolated let provider: AIProvider
    private var validationError: AIServiceError?
    private var wordResult: Result<AIWordResolutionResponse, AIServiceError>?
    private var wordDelay: Duration?
    private var explanationResult: Result<AIContextExplanation, AIServiceError>?
    private(set) var validationCallCount = 0
    private(set) var wordCallCount = 0
    private(set) var lastWordRequest: AIWordResolutionRequest?

    init(provider: AIProvider = .openAI) {
        self.provider = provider
    }

    func setValidationError(_ error: AIServiceError?) {
        validationError = error
    }

    func setWordResult(_ result: Result<AIWordResolutionResponse, AIServiceError>) {
        wordResult = result
    }

    func setWordDelay(_ delay: Duration?) {
        wordDelay = delay
    }

    func setExplanationResult(_ result: Result<AIContextExplanation, AIServiceError>) {
        explanationResult = result
    }

    func validateCredential(_ apiKey: String) async throws {
        validationCallCount += 1
        if let validationError { throw validationError }
        guard !apiKey.isEmpty else { throw AIServiceError.noCredential }
    }

    func resolveWord(
        _ request: AIWordResolutionRequest,
        apiKey: String
    ) async throws -> AIWordResolutionResponse {
        wordCallCount += 1
        lastWordRequest = request
        guard !apiKey.isEmpty else { throw AIServiceError.noCredential }
        if let wordDelay {
            try await Task.sleep(for: wordDelay)
        }
        guard let wordResult else { throw AIServiceError.malformedResponse }
        return try wordResult.get()
    }

    func explainInContext(
        _ request: AIContextExplanationRequest,
        apiKey: String
    ) async throws -> AIContextExplanation {
        guard !apiKey.isEmpty else { throw AIServiceError.noCredential }
        guard let explanationResult else { throw AIServiceError.malformedResponse }
        return try explanationResult.get()
    }
}
