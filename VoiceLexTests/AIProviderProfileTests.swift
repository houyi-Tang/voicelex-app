import XCTest
import VoiceLexCore
@testable import VoiceLex

@MainActor
final class AIProviderProfileTests: XCTestCase {
    func testEveryFirstClassProviderHasATextOnlyPreset() throws {
        for provider in [AIProvider.openAI, .deepSeek, .qwen, .kimi] {
            let profile = try XCTUnwrap(AIProviderProfile.preset(for: provider))

            XCTAssertEqual(profile.provider, provider)
            XCTAssertEqual(profile.baseURL.scheme, "https")
            XCTAssertFalse(profile.model.isEmpty)
            XCTAssertTrue(profile.capabilities.contains(.text))
            XCTAssertFalse(profile.capabilities.contains(.audio))
            XCTAssertFalse(profile.capabilities.contains(.vision))
        }
    }

    func testFirstClassProviderModelsMatchVerifiedCatalogs() throws {
        XCTAssertEqual(
            try XCTUnwrap(AIProviderProfile.preset(for: .openAI)).model,
            "gpt-5.6-luna"
        )
        XCTAssertEqual(
            try XCTUnwrap(AIProviderProfile.preset(for: .deepSeek)).model,
            "deepseek-v4-flash"
        )
        XCTAssertEqual(
            try XCTUnwrap(AIProviderProfile.preset(for: .qwen)).model,
            "qwen-plus"
        )
        XCTAssertEqual(
            try XCTUnwrap(AIProviderProfile.preset(for: .kimi)).model,
            "kimi-k3"
        )
    }

    func testCustomProfileRequiresHTTPSAndModel() throws {
        XCTAssertThrowsAIError(.invalidConfiguration) {
            _ = try AIProviderProfile.custom(baseURLText: "http://example.com/v1", model: "model")
        }
        XCTAssertThrowsAIError(.invalidConfiguration) {
            _ = try AIProviderProfile.custom(baseURLText: "https://example.com/v1", model: "")
        }

        let profile = try AIProviderProfile.custom(
            baseURLText: " https://example.com/v1 ",
            model: " local-model "
        )
        XCTAssertEqual(profile.baseURL.absoluteString, "https://example.com/v1")
        XCTAssertEqual(profile.model, "local-model")
        XCTAssertEqual(profile.capabilities, [.text])
    }

    func testPersistedUnsupportedProviderFallsBackToOpenAI() throws {
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        preferences.set(AIProvider.anthropic.rawValue, forKey: AISettingsKeys.selectedProvider)

        XCTAssertEqual(AIProviderPreferences.selectedProvider(in: preferences), .openAI)
    }

    func testFactoryRoutesPresetsToTheirDeclaredProvider() throws {
        let client = MockHTTPClient(
            result: .success(HTTPResponse(data: Data(), statusCode: 200))
        )
        let factory = AIProviderFactory(httpClient: client)

        for provider in [AIProvider.openAI, .deepSeek, .qwen, .kimi] {
            let profile = try XCTUnwrap(AIProviderProfile.preset(for: provider))
            let implementation = try factory.makeProvider(profile: profile)
            XCTAssertEqual(implementation.provider, provider)
        }
    }

    func testFactoryReportsUnsupportedProviderClearly() {
        let profile = AIProviderProfile(
            provider: .anthropic,
            baseURL: URL(string: "https://api.anthropic.com")!,
            model: "unsupported",
            capabilities: [.text]
        )

        XCTAssertThrowsAIError(.unsupportedProvider) {
            _ = try AIProviderFactory().makeProvider(profile: profile)
        }
    }

    private func XCTAssertThrowsAIError(
        _ expected: AIServiceError,
        operation: () throws -> Void
    ) {
        do {
            try operation()
            XCTFail("Expected \(expected)")
        } catch let error as AIServiceError {
            XCTAssertEqual(error, expected)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
