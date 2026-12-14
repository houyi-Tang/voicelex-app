import XCTest
import VoiceLexCore
@testable import VoiceLex

@MainActor
final class AISettingsViewModelTests: XCTestCase {
    func testNoAPIKeyPathDoesNotCallProvider() async {
        let provider = MockAIProvider()
        let viewModel = AISettingsViewModel(
            keyStore: APIKeyStore(secureStore: MockSecureStore()),
            aiProvider: provider
        )

        await viewModel.testConnection()

        guard case .failed(let error) = viewModel.connectionState else {
            return XCTFail("Expected missing credential failure")
        }
        let message = error.message(locale: Locale(identifier: "en"))
        XCTAssertTrue(message.contains("API key"))
        let callCount = await provider.validationCallCount
        XCTAssertEqual(callCount, 0)
    }

    func testSaveTestAndDeleteCredential() async {
        let provider = MockAIProvider()
        let viewModel = AISettingsViewModel(
            keyStore: APIKeyStore(secureStore: MockSecureStore()),
            aiProvider: provider
        )

        viewModel.apiKeyDraft = "secret"
        viewModel.saveKey()
        XCTAssertTrue(viewModel.hasStoredKey)
        XCTAssertTrue(viewModel.apiKeyDraft.isEmpty)

        await viewModel.testConnection()
        XCTAssertEqual(viewModel.connectionState, .succeeded)

        viewModel.deleteKey()
        XCTAssertFalse(viewModel.hasStoredKey)
        XCTAssertEqual(viewModel.connectionState, .idle)
    }

    func testInvalidCredentialIsTypedAndNonDestructive() async {
        let provider = MockAIProvider()
        await provider.setValidationError(.invalidCredential)
        let viewModel = AISettingsViewModel(
            keyStore: APIKeyStore(secureStore: MockSecureStore()),
            aiProvider: provider
        )
        viewModel.apiKeyDraft = "wrong"
        viewModel.saveKey()

        await viewModel.testConnection()

        XCTAssertTrue(viewModel.hasStoredKey)
        guard case .failed(let error) = viewModel.connectionState else {
            return XCTFail("Expected invalid credential failure")
        }
        let message = error.message(locale: Locale(identifier: "en"))
        XCTAssertTrue(message.contains("rejected"))
    }

    func testNetworkFailureKeepsStoredCredential() async {
        let provider = MockAIProvider()
        await provider.setValidationError(.networkUnavailable)
        let viewModel = AISettingsViewModel(
            keyStore: APIKeyStore(secureStore: MockSecureStore()),
            aiProvider: provider
        )
        viewModel.apiKeyDraft = "offline-key"
        viewModel.saveKey()

        await viewModel.testConnection()

        XCTAssertTrue(viewModel.hasStoredKey)
        guard case .failed(let error) = viewModel.connectionState else {
            return XCTFail("Expected network failure")
        }
        let message = error.message(locale: Locale(identifier: "en"))
        XCTAssertTrue(message.contains("Local lookup still works"))
    }

    func testSwitchingProviderKeepsCredentialsIsolated() throws {
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        let keyStore = APIKeyStore(secureStore: MockSecureStore())
        let viewModel = AISettingsViewModel(
            keyStore: keyStore,
            aiProvider: MockAIProvider(),
            preferences: preferences
        )

        viewModel.apiKeyDraft = "openai-key"
        viewModel.saveKey()
        viewModel.selectedProvider = .deepSeek
        XCTAssertFalse(viewModel.hasStoredKey)

        viewModel.apiKeyDraft = "deepseek-key"
        viewModel.saveKey()
        viewModel.selectedProvider = .openAI

        XCTAssertTrue(viewModel.hasStoredKey)
        XCTAssertEqual(try keyStore.load(for: .openAI), "openai-key")
        XCTAssertEqual(try keyStore.load(for: .deepSeek), "deepseek-key")
        XCTAssertEqual(
            preferences.string(forKey: AISettingsKeys.selectedProvider),
            AIProvider.openAI.rawValue
        )
    }

    func testCustomFieldsArePersistedWithoutContainingTheAPIKey() throws {
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        let viewModel = AISettingsViewModel(
            provider: .customOpenAICompatible,
            keyStore: APIKeyStore(secureStore: MockSecureStore()),
            aiProvider: MockAIProvider(provider: .customOpenAICompatible),
            preferences: preferences
        )

        viewModel.customBaseURL = "https://example.com/v1"
        viewModel.customModel = "local-model"
        viewModel.apiKeyDraft = "must-stay-in-keychain"
        viewModel.saveKey()

        XCTAssertEqual(
            preferences.string(forKey: AISettingsKeys.customBaseURL),
            "https://example.com/v1"
        )
        XCTAssertEqual(
            preferences.string(forKey: AISettingsKeys.customModel),
            "local-model"
        )
        XCTAssertFalse(preferences.dictionaryRepresentation().description.contains("must-stay-in-keychain"))
    }
}
