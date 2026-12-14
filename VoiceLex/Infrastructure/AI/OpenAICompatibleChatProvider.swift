import Foundation
import os
import VoiceLexCore

struct OpenAICompatibleChatProvider: AIProviding {
    let provider: AIProvider
    let profile: AIProviderProfile

    private let httpClient: any HTTPClient
    private let configuration: AIConfiguration

    init(
        profile: AIProviderProfile,
        httpClient: any HTTPClient = URLSessionHTTPClient(),
        configuration: AIConfiguration = .default
    ) {
        self.provider = profile.provider
        self.profile = profile
        self.httpClient = httpClient
        self.configuration = configuration
    }

    func validateCredential(_ apiKey: String) async throws {
        let response = try await send(
            path: "models",
            method: "GET",
            apiKey: apiKey,
            body: nil
        )
        guard provider != .customOpenAICompatible else { return }
        try validateConfiguredModel(in: response.data, apiKey: apiKey)
    }

    func resolveWord(
        _ request: AIWordResolutionRequest,
        apiKey: String
    ) async throws -> AIWordResolutionResponse {
        let response = try await sendChat(
            prompt: """
            Select exactly one word from candidates. Return one JSON object with keys \
            selected_word, confidence, and reason_code. Do not select any other word.
            \(try encodedPrompt(request))
            """,
            apiKey: apiKey
        )
        let resolved = try decode(
            AIWordResolutionResponse.self,
            from: response,
            apiKey: apiKey
        )
        let allowedWords = Set(request.candidates.map { $0.word.lowercased() })
        guard allowedWords.contains(resolved.selectedWord.lowercased()) else {
            AppLogger.ai.error(
                "\(provider.rawValue, privacy: .public) response malformed at candidate allowlist; candidateCount=\(request.candidates.count, privacy: .public)"
            )
            throw AIServiceError.malformedResponse
        }
        return resolved
    }

    func explainInContext(
        _ request: AIContextExplanationRequest,
        apiKey: String
    ) async throws -> AIContextExplanation {
        let response = try await sendChat(
            prompt: """
            Explain the target word only in the supplied sentence. Return one JSON object \
            with keys word, part_of_speech, explanation, and note.
            \(try encodedPrompt(request))
            """,
            apiKey: apiKey
        )
        return try decode(AIContextExplanation.self, from: response, apiKey: apiKey)
    }

    private func sendChat(prompt: String, apiKey: String) async throws -> Data {
        var body: [String: Any] = [
            "model": profile.model,
            "messages": [
                [
                    "role": "system",
                    "content": "Return valid JSON only. Never include Markdown fences."
                ],
                [
                    "role": "user",
                    "content": prompt
                ]
            ],
            "stream": false,
            "temperature": 0,
            "max_tokens": configuration.maximumChatCompletionTokens
        ]
        if provider == .deepSeek {
            body["thinking"] = ["type": "disabled"]
        }
        if profile.capabilities.contains(.jsonObject) {
            body["response_format"] = ["type": "json_object"]
        }

        let response = try await send(
            path: "chat/completions",
            method: "POST",
            apiKey: apiKey,
            body: body
        )
        return try chatContentData(from: response.data, apiKey: apiKey)
    }

    private func send(
        path: String,
        method: String,
        apiKey: String,
        body: [String: Any]?
    ) async throws -> HTTPResponse {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else { throw AIServiceError.noCredential }

        var request = URLRequest(url: profile.baseURL.appending(path: path))
        request.httpMethod = method
        request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let response = try await httpClient.send(request)
        try validateStatus(response, apiKey: trimmedKey)
        return response
    }

    /// Only structural metadata (`bodyBytes`/`shape`/`has*`) is logged with `.public`
    /// privacy. `redactedDetail` is provider-controlled free text — the Custom
    /// OpenAI-compatible provider controls every field, including `type`/`code`/`param` —
    /// and must stay `.private` even after exact-match redaction of the known request key.
    private func validateStatus(_ response: HTTPResponse, apiKey: String) throws {
        guard (200..<300).contains(response.statusCode) else {
            let diagnostics = response.errorDiagnostics(knownSecrets: [apiKey])
            AppLogger.ai.error(
                """
                \(provider.rawValue, privacy: .public) request rejected: status=\(response.statusCode, privacy: .public) \
                bodyBytes=\(diagnostics.bodyBytes, privacy: .public) shape=\(diagnostics.shape, privacy: .public) \
                hasType=\(diagnostics.hasType, privacy: .public) hasCode=\(diagnostics.hasCode, privacy: .public) \
                hasParam=\(diagnostics.hasParam, privacy: .public) hasMessage=\(diagnostics.hasMessage, privacy: .public) \
                detail=\(diagnostics.redactedDetail, privacy: .private)
                """
            )
            switch response.statusCode {
            case 401, 403:
                throw AIServiceError.invalidCredential
            case 402:
                throw AIServiceError.quotaExceeded
            case 429:
                let code = providerErrorCode(in: response.data)
                if code == "insufficient_quota" || code == "quota_exceeded" {
                    throw AIServiceError.quotaExceeded
                }
                throw AIServiceError.rateLimited
            default:
                if AIProviderResponseInspector.indicatesUnavailableModel(
                    in: response.data,
                    provider: provider
                ) || (response.statusCode == 404 && provider != .customOpenAICompatible) {
                    throw AIServiceError.modelUnavailable
                }
                throw AIServiceError.providerRejected
            }
        }
    }

    private func providerErrorCode(in data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if let error = object["error"] as? [String: Any] {
            return error["code"] as? String
        }
        return object["code"] as? String
    }

    private func chatContentData(from data: Data, apiKey: String) throws -> Data {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = object["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String,
              let contentData = content.data(using: .utf8) else {
            logMalformedResponse(
                stage: "chat envelope",
                data: data,
                knownSecrets: [apiKey]
            )
            throw AIServiceError.malformedResponse
        }
        return contentData
    }

    private func encodedPrompt<T: Encodable>(_ value: T) throws -> String {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data: Data
        do {
            data = try encoder.encode(value)
        } catch {
            AppLogger.ai.error(
                "\(provider.rawValue, privacy: .public) response malformed at prompt encoding"
            )
            throw AIServiceError.malformedResponse
        }
        guard let text = String(data: data, encoding: .utf8) else {
            AppLogger.ai.error(
                "\(provider.rawValue, privacy: .public) response malformed at prompt UTF-8 conversion"
            )
            throw AIServiceError.malformedResponse
        }
        return text
    }

    private func decode<T: Decodable>(
        _ type: T.Type,
        from data: Data,
        apiKey: String
    ) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            logMalformedResponse(
                stage: "structured JSON decode",
                data: data,
                knownSecrets: [apiKey]
            )
            throw AIServiceError.malformedResponse
        }
    }

    private func validateConfiguredModel(in data: Data, apiKey: String) throws {
        guard let modelIDs = AIProviderResponseInspector.availableModelIDs(in: data) else {
            logMalformedResponse(
                stage: "model catalog",
                data: data,
                knownSecrets: [apiKey]
            )
            throw AIServiceError.malformedResponse
        }
        guard modelIDs.contains(profile.model) else {
            AppLogger.ai.error(
                "\(provider.rawValue, privacy: .public) configured model is absent from model catalog; catalogCount=\(modelIDs.count, privacy: .public)"
            )
            throw AIServiceError.modelUnavailable
        }
    }

    private func logMalformedResponse(
        stage: String,
        data: Data,
        knownSecrets: [String]
    ) {
        let exactSecrets = knownSecrets.flatMap {
            [$0, $0.trimmingCharacters(in: .whitespacesAndNewlines)]
        }
        let diagnostics = DiagnosticRedaction.diagnostics(
            forErrorBody: data,
            knownSecrets: exactSecrets
        )
        AppLogger.ai.error(
            """
            \(provider.rawValue, privacy: .public) response malformed at \(stage, privacy: .public): \
            bodyBytes=\(diagnostics.bodyBytes, privacy: .public) shape=\(diagnostics.shape, privacy: .public) \
            hasType=\(diagnostics.hasType, privacy: .public) hasCode=\(diagnostics.hasCode, privacy: .public) \
            hasParam=\(diagnostics.hasParam, privacy: .public) hasMessage=\(diagnostics.hasMessage, privacy: .public) \
            detail=\(diagnostics.redactedDetail, privacy: .private)
            """
        )
    }
}
