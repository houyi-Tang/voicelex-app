import Foundation
import os
import VoiceLexCore

struct OpenAIProvider: AIProviding {
    let provider = AIProvider.openAI

    private let httpClient: any HTTPClient
    private let baseURL: URL
    private let model: String

    init(
        httpClient: any HTTPClient = URLSessionHTTPClient(),
        configuration: AIConfiguration = .default
    ) {
        self.httpClient = httpClient
        self.baseURL = configuration.baseURL
        self.model = configuration.model
    }

    func validateCredential(_ apiKey: String) async throws {
        let response = try await send(
            path: "models",
            method: "GET",
            apiKey: apiKey,
            body: nil
        )
        guard let modelIDs = AIProviderResponseInspector.availableModelIDs(in: response.data) else {
            logMalformedResponse(
                stage: "model catalog",
                data: response.data,
                knownSecrets: [apiKey]
            )
            throw AIServiceError.malformedResponse
        }
        guard modelIDs.contains(model) else {
            AppLogger.ai.error(
                "OpenAI configured model is absent from model catalog; catalogCount=\(modelIDs.count, privacy: .public)"
            )
            throw AIServiceError.modelUnavailable
        }
    }

    func resolveWord(
        _ request: AIWordResolutionRequest,
        apiKey: String
    ) async throws -> AIWordResolutionResponse {
        let prompt = try encodedPrompt(request)
        let body = structuredRequestBody(
            prompt: """
            Select exactly one word from the supplied candidates. Use only the transcript, \
            candidate scores, mode, and optional local sentence. Return no prose outside the schema.
            \(prompt)
            """,
            schemaName: "word_resolution",
            schema: Self.wordResolutionSchema
        )
        let response = try await send(
            path: "responses",
            method: "POST",
            apiKey: apiKey,
            body: body
        )
        let data = try structuredOutputData(
            from: response.data,
            knownSecrets: [apiKey]
        )
        let resolved = try decode(
            AIWordResolutionResponse.self,
            from: data,
            knownSecrets: [apiKey]
        )
        let allowedWords = Set(request.candidates.map { $0.word.lowercased() })
        guard allowedWords.contains(resolved.selectedWord.lowercased()) else {
            AppLogger.ai.error(
                "OpenAI response malformed at candidate allowlist; candidateCount=\(request.candidates.count, privacy: .public)"
            )
            throw AIServiceError.malformedResponse
        }
        return resolved
    }

    func explainInContext(
        _ request: AIContextExplanationRequest,
        apiKey: String
    ) async throws -> AIContextExplanation {
        let prompt = try encodedPrompt(request)
        let body = structuredRequestBody(
            prompt: """
            Explain the target word only in the supplied local sentence. Respect the target \
            language and maximum length. Return no prose outside the schema.
            \(prompt)
            """,
            schemaName: "context_explanation",
            schema: Self.contextExplanationSchema
        )
        let response = try await send(
            path: "responses",
            method: "POST",
            apiKey: apiKey,
            body: body
        )
        let data = try structuredOutputData(
            from: response.data,
            knownSecrets: [apiKey]
        )
        return try decode(
            AIContextExplanation.self,
            from: data,
            knownSecrets: [apiKey]
        )
    }

    private func send(
        path: String,
        method: String,
        apiKey: String,
        body: [String: Any]?
    ) async throws -> HTTPResponse {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else { throw AIServiceError.noCredential }

        var request = URLRequest(url: baseURL.appending(path: path))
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
    /// privacy. `redactedDetail` is provider-controlled free text — even after exact-match
    /// redaction of the known request key — and must stay `.private`.
    private func validateStatus(_ response: HTTPResponse, apiKey: String) throws {
        guard (200..<300).contains(response.statusCode) else {
            let diagnostics = response.errorDiagnostics(knownSecrets: [apiKey])
            AppLogger.ai.error(
                """
                OpenAI request rejected: status=\(response.statusCode, privacy: .public) \
                bodyBytes=\(diagnostics.bodyBytes, privacy: .public) shape=\(diagnostics.shape, privacy: .public) \
                hasType=\(diagnostics.hasType, privacy: .public) hasCode=\(diagnostics.hasCode, privacy: .public) \
                hasParam=\(diagnostics.hasParam, privacy: .public) hasMessage=\(diagnostics.hasMessage, privacy: .public) \
                detail=\(diagnostics.redactedDetail, privacy: .private)
                """
            )
            switch response.statusCode {
            case 401, 403:
                throw AIServiceError.invalidCredential
            case 429:
                if providerErrorCode(in: response.data) == "insufficient_quota" {
                    throw AIServiceError.quotaExceeded
                }
                throw AIServiceError.rateLimited
            default:
                if AIProviderResponseInspector.indicatesUnavailableModel(
                    in: response.data,
                    provider: .openAI
                ) || response.statusCode == 404 {
                    throw AIServiceError.modelUnavailable
                }
                throw AIServiceError.providerRejected
            }
        }
    }

    private func providerErrorCode(in data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let error = object["error"] as? [String: Any] else {
            return nil
        }
        return error["code"] as? String
    }

    private func encodedPrompt<T: Encodable>(_ value: T) throws -> String {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data: Data
        do {
            data = try encoder.encode(value)
        } catch {
            AppLogger.ai.error("OpenAI response malformed at prompt encoding")
            throw AIServiceError.malformedResponse
        }
        guard let text = String(data: data, encoding: .utf8) else {
            AppLogger.ai.error("OpenAI response malformed at prompt UTF-8 conversion")
            throw AIServiceError.malformedResponse
        }
        return text
    }

    private func structuredRequestBody(
        prompt: String,
        schemaName: String,
        schema: [String: Any]
    ) -> [String: Any] {
        [
            "model": model,
            "input": prompt,
            "store": false,
            "text": [
                "format": [
                    "type": "json_schema",
                    "name": schemaName,
                    "strict": true,
                    "schema": schema
                ]
            ]
        ]
    }

    private func structuredOutputData(
        from data: Data,
        knownSecrets: [String]
    ) throws -> Data {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            logMalformedResponse(
                stage: "responses envelope",
                data: data,
                knownSecrets: knownSecrets
            )
            throw AIServiceError.malformedResponse
        }

        if let outputText = object["output_text"] as? String,
           let outputData = outputText.data(using: .utf8) {
            return outputData
        }

        guard let output = object["output"] as? [[String: Any]] else {
            logMalformedResponse(
                stage: "responses output array",
                data: data,
                knownSecrets: knownSecrets
            )
            throw AIServiceError.malformedResponse
        }
        for item in output {
            guard let content = item["content"] as? [[String: Any]] else { continue }
            for part in content where part["type"] as? String == "output_text" {
                if let text = part["text"] as? String, let outputData = text.data(using: .utf8) {
                    return outputData
                }
            }
        }
        logMalformedResponse(
            stage: "responses output text",
            data: data,
            knownSecrets: knownSecrets
        )
        throw AIServiceError.malformedResponse
    }

    private func decode<T: Decodable>(
        _ type: T.Type,
        from data: Data,
        knownSecrets: [String]
    ) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            logMalformedResponse(
                stage: "structured JSON decode",
                data: data,
                knownSecrets: knownSecrets
            )
            throw AIServiceError.malformedResponse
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
            OpenAI response malformed at \(stage, privacy: .public): \
            bodyBytes=\(diagnostics.bodyBytes, privacy: .public) shape=\(diagnostics.shape, privacy: .public) \
            hasType=\(diagnostics.hasType, privacy: .public) hasCode=\(diagnostics.hasCode, privacy: .public) \
            hasParam=\(diagnostics.hasParam, privacy: .public) hasMessage=\(diagnostics.hasMessage, privacy: .public) \
            detail=\(diagnostics.redactedDetail, privacy: .private)
            """
        )
    }

    private static let wordResolutionSchema: [String: Any] = [
        "type": "object",
        "properties": [
            "selected_word": ["type": "string"],
            "confidence": ["type": "number", "minimum": 0, "maximum": 1],
            "reason_code": ["type": "string"]
        ],
        "required": ["selected_word", "confidence", "reason_code"],
        "additionalProperties": false
    ]

    private static let contextExplanationSchema: [String: Any] = [
        "type": "object",
        "properties": [
            "word": ["type": "string"],
            "part_of_speech": ["type": "string"],
            "explanation": ["type": "string"],
            "note": ["type": ["string", "null"]]
        ],
        "required": ["word", "part_of_speech", "explanation", "note"],
        "additionalProperties": false
    ]
}
