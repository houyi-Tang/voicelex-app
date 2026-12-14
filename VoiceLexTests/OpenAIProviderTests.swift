import XCTest
import VoiceLexCore
@testable import VoiceLex

@MainActor
final class OpenAIProviderTests: XCTestCase {
    func testCredentialValidationUsesBearerHeaderWithoutRequestBody() async throws {
        let response = HTTPResponse(
            data: Data(#"{"data":[{"id":"gpt-5.6-luna"}]}"#.utf8),
            statusCode: 200
        )
        let client = MockHTTPClient(result: .success(response))
        let provider = OpenAIProvider(httpClient: client)

        try await provider.validateCredential("test-secret")

        let request = await client.lastRequest
        XCTAssertEqual(request?.url?.absoluteString, "https://api.openai.com/v1/models")
        XCTAssertEqual(request?.value(forHTTPHeaderField: "Authorization"), "Bearer test-secret")
        XCTAssertNil(request?.httpBody)
    }

    func testCredentialValidationRejectsUnavailableConfiguredModel() async {
        let response = HTTPResponse(
            data: Data(#"{"data":[{"id":"different-model"}]}"#.utf8),
            statusCode: 200
        )
        let provider = OpenAIProvider(httpClient: MockHTTPClient(result: .success(response)))

        await XCTAssertThrowsAIError(.modelUnavailable) {
            try await provider.validateCredential("test-secret")
        }
    }

    func testResolveWordDecodesStructuredCandidate() async throws {
        let response = try responseEnvelope(
            #"{"selected_word":"melancholy","confidence":0.91,"reason_code":"candidate_match"}"#
        )
        let client = MockHTTPClient(result: .success(response))
        let provider = OpenAIProvider(httpClient: client)
        let request = AIWordResolutionRequest(
            mode: .auto,
            transcript: "mel and collie",
            candidates: [
                AIWordCandidate(word: "melancholy", score: 0.62),
                AIWordCandidate(word: "melody", score: 0.37)
            ],
            contextSentence: "A melancholy tune drifted down the corridor."
        )

        let result = try await provider.resolveWord(request, apiKey: "test-secret")

        XCTAssertEqual(result.selectedWord, "melancholy")
        let sentRequest = await client.lastRequest
        let body = try XCTUnwrap(sentRequest?.httpBody)
        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: body) as? [String: Any]
        )
        XCTAssertEqual(object["store"] as? Bool, false)
    }

    func testResolveWordRejectsSelectionOutsideLocalCandidates() async throws {
        let response = try responseEnvelope(
            #"{"selected_word":"unrelated","confidence":0.99,"reason_code":"guess"}"#
        )
        let client = MockHTTPClient(result: .success(response))
        let provider = OpenAIProvider(httpClient: client)
        let request = AIWordResolutionRequest(
            mode: .auto,
            transcript: "mel and collie",
            candidates: [AIWordCandidate(word: "melancholy", score: 0.62)]
        )

        do {
            _ = try await provider.resolveWord(request, apiKey: "test-secret")
            XCTFail("Expected malformed response")
        } catch let error as AIServiceError {
            XCTAssertEqual(error, .malformedResponse)
        }
    }

    func testAuthenticationAndQuotaErrorsAreClassified() async {
        let unauthorized = MockHTTPClient(
            result: .success(HTTPResponse(data: Data(), statusCode: 401))
        )
        let invalidProvider = OpenAIProvider(httpClient: unauthorized)
        await XCTAssertThrowsAIError(.invalidCredential) {
            try await invalidProvider.validateCredential("wrong")
        }

        let quotaBody = Data(#"{"error":{"code":"insufficient_quota"}}"#.utf8)
        let quota = MockHTTPClient(
            result: .success(HTTPResponse(data: quotaBody, statusCode: 429))
        )
        let quotaProvider = OpenAIProvider(httpClient: quota)
        await XCTAssertThrowsAIError(.quotaExceeded) {
            try await quotaProvider.validateCredential("valid")
        }
    }

    func testModelNotFoundErrorIsActionable() async {
        let body = Data(
            #"{"error":{"type":"invalid_request_error","code":"model_not_found","message":"Model does not exist"}}"#.utf8
        )
        let client = MockHTTPClient(
            result: .success(HTTPResponse(data: body, statusCode: 400))
        )
        let provider = OpenAIProvider(httpClient: client)

        await XCTAssertThrowsAIError(.modelUnavailable) {
            try await provider.validateCredential("valid")
        }
    }

    private func responseEnvelope(_ output: String) throws -> HTTPResponse {
        let data = try JSONSerialization.data(withJSONObject: [
            "output": [
                [
                    "content": [
                        ["type": "output_text", "text": output]
                    ]
                ]
            ]
        ])
        return HTTPResponse(data: data, statusCode: 200)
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
