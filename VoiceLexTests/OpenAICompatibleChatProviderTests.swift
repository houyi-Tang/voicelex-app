import XCTest
import VoiceLexCore
@testable import VoiceLex

@MainActor
final class OpenAICompatibleChatProviderTests: XCTestCase {
    func testCredentialValidationUsesSelectedProviderEndpoint() async throws {
        let client = MockHTTPClient(
            result: .success(
                HTTPResponse(
                    data: Data(#"{"data":[{"id":"deepseek-v4-flash"}]}"#.utf8),
                    statusCode: 200
                )
            )
        )
        let profile = try XCTUnwrap(AIProviderProfile.preset(for: .deepSeek))
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)

        try await provider.validateCredential("deepseek-secret")

        let request = await client.lastRequest
        XCTAssertEqual(request?.url?.absoluteString, "https://api.deepseek.com/models")
        XCTAssertEqual(
            request?.value(forHTTPHeaderField: "Authorization"),
            "Bearer deepseek-secret"
        )
        XCTAssertNil(request?.httpBody)
    }

    func testCredentialValidationRejectsUnavailableConfiguredModel() async throws {
        let client = MockHTTPClient(
            result: .success(
                HTTPResponse(
                    data: Data(#"{"data":[{"id":"different-model"}]}"#.utf8),
                    statusCode: 200
                )
            )
        )
        let profile = try XCTUnwrap(AIProviderProfile.preset(for: .qwen))
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)

        await XCTAssertThrowsAIError(.modelUnavailable) {
            try await provider.validateCredential("qwen-secret")
        }
    }

    func testCustomCredentialValidationAcceptsNonstandardModelCatalog() async throws {
        let client = MockHTTPClient(
            result: .success(
                HTTPResponse(data: Data(#"{"status":"ok"}"#.utf8), statusCode: 200)
            )
        )
        let profile = try AIProviderProfile.custom(
            baseURLText: "https://example.com/v1",
            model: "local-model"
        )
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)

        try await provider.validateCredential("custom-secret")
    }

    func testCustomCredentialValidationDoesNotRejectGatewayModelAlias() async throws {
        let client = MockHTTPClient(
            result: .success(
                HTTPResponse(
                    data: Data(#"{"data":[{"id":"llama3:70b"}]}"#.utf8),
                    statusCode: 200
                )
            )
        )
        let profile = try AIProviderProfile.custom(
            baseURLText: "https://example.com/v1",
            model: "llama-3-70b-local"
        )
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)

        try await provider.validateCredential("custom-secret")
    }

    func testResolveWordUsesChatCompletionsAndStrictLocalAllowlist() async throws {
        let content = #"{"selected_word":"melody","confidence":0.88,"reason_code":"candidate_match"}"#
        let client = MockHTTPClient(result: .success(try chatEnvelope(content)))
        let profile = try XCTUnwrap(AIProviderProfile.preset(for: .qwen))
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)
        let request = wordRequest()

        let response = try await provider.resolveWord(request, apiKey: "qwen-secret")

        XCTAssertEqual(response.selectedWord, "melody")
        let capturedRequest = await client.lastRequest
        let sentRequest = try XCTUnwrap(capturedRequest)
        XCTAssertEqual(
            sentRequest.url?.absoluteString,
            "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions"
        )
        let body = try XCTUnwrap(sentRequest.httpBody)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(object["model"] as? String, "qwen-plus")
        XCTAssertNotNil(object["response_format"])
        XCTAssertEqual(object["max_tokens"] as? Int, AIConfiguration.default.maximumChatCompletionTokens)
    }

    func testResolveWordRejectsWordOutsideCandidates() async throws {
        let content = #"{"selected_word":"unrelated","confidence":0.99,"reason_code":"guess"}"#
        let client = MockHTTPClient(result: .success(try chatEnvelope(content)))
        let profile = try XCTUnwrap(AIProviderProfile.preset(for: .kimi))
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)

        await XCTAssertThrowsAIError(.malformedResponse) {
            _ = try await provider.resolveWord(self.wordRequest(), apiKey: "kimi-secret")
        }
    }

    func testPayloadContainsNoAudioImageOrFullPageFields() async throws {
        let content = #"{"selected_word":"melody","confidence":0.88,"reason_code":"candidate_match"}"#
        let client = MockHTTPClient(result: .success(try chatEnvelope(content)))
        let profile = try XCTUnwrap(AIProviderProfile.preset(for: .deepSeek))
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)

        _ = try await provider.resolveWord(wordRequest(), apiKey: "secret")

        let capturedRequest = await client.lastRequest
        let body = try XCTUnwrap(capturedRequest?.httpBody)
        let serialized = try XCTUnwrap(String(data: body, encoding: .utf8))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertFalse(serialized.contains("image"))
        XCTAssertFalse(serialized.contains("audio"))
        XCTAssertFalse(serialized.contains("page_words"))
        XCTAssertTrue(serialized.contains("context_sentence"))
        let thinking = try XCTUnwrap(object["thinking"] as? [String: String])
        XCTAssertEqual(thinking["type"], "disabled")
    }

    func testInsufficientBalanceIsReportedAsQuotaExceeded() async throws {
        let client = MockHTTPClient(
            result: .success(HTTPResponse(data: Data(), statusCode: 402))
        )
        let profile = try XCTUnwrap(AIProviderProfile.preset(for: .deepSeek))
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)

        await XCTAssertThrowsAIError(.quotaExceeded) {
            try await provider.validateCredential("deepseek-secret")
        }
    }

    func testProviderModelNotFoundErrorsAreActionable() async throws {
        let qwenClient = MockHTTPClient(
            result: .success(
                HTTPResponse(
                    data: Data(#"{"code":"ModelNotFound","message":"The model does not exist"}"#.utf8),
                    statusCode: 400
                )
            )
        )
        let qwenProfile = try XCTUnwrap(AIProviderProfile.preset(for: .qwen))
        let qwenProvider = OpenAICompatibleChatProvider(
            profile: qwenProfile,
            httpClient: qwenClient
        )
        await XCTAssertThrowsAIError(.modelUnavailable) {
            try await qwenProvider.validateCredential("qwen-secret")
        }

        let kimiClient = MockHTTPClient(
            result: .success(
                HTTPResponse(
                    data: Data(#"{"error":{"type":"resource_not_found_error"}}"#.utf8),
                    statusCode: 404
                )
            )
        )
        let kimiProfile = try XCTUnwrap(AIProviderProfile.preset(for: .kimi))
        let kimiProvider = OpenAICompatibleChatProvider(
            profile: kimiProfile,
            httpClient: kimiClient
        )
        await XCTAssertThrowsAIError(.modelUnavailable) {
            try await kimiProvider.validateCredential("kimi-secret")
        }
    }

    func testCustomProfileOmitsOptionalJSONMode() async throws {
        let content = #"{"selected_word":"melody","confidence":0.88,"reason_code":"candidate_match"}"#
        let client = MockHTTPClient(result: .success(try chatEnvelope(content)))
        let profile = try AIProviderProfile.custom(
            baseURLText: "https://example.com/v1",
            model: "custom-model"
        )
        let provider = OpenAICompatibleChatProvider(profile: profile, httpClient: client)

        _ = try await provider.resolveWord(wordRequest(), apiKey: "secret")

        let capturedRequest = await client.lastRequest
        let body = try XCTUnwrap(capturedRequest?.httpBody)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertNil(object["response_format"])
    }

    private func wordRequest() -> AIWordResolutionRequest {
        AIWordResolutionRequest(
            mode: .auto,
            transcript: "mel",
            candidates: [
                AIWordCandidate(word: "melody", score: 0.63),
                AIWordCandidate(word: "melancholy", score: 0.51)
            ],
            contextSentence: "A melody drifted down the corridor."
        )
    }

    private func chatEnvelope(_ content: String) throws -> HTTPResponse {
        HTTPResponse(
            data: try JSONSerialization.data(withJSONObject: [
                "choices": [
                    ["message": ["role": "assistant", "content": content]]
                ]
            ]),
            statusCode: 200
        )
    }

    private func XCTAssertThrowsAIError(
        _ expected: AIServiceError,
        operation: () async throws -> Void
    ) async {
        do {
            try await operation()
            XCTFail("Expected \(expected)")
        } catch let error as AIServiceError {
            XCTAssertEqual(error, expected)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
