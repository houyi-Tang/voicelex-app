import Foundation
import Observation
import VoiceLexCore

@MainActor
@Observable
final class AISettingsViewModel {
    var apiKeyDraft = ""
    var selectedProvider: AIProvider {
        didSet {
            guard selectedProvider != oldValue else { return }
            preferences.set(selectedProvider.rawValue, forKey: AISettingsKeys.selectedProvider)
            apiKeyDraft = ""
            connectionState = .idle
            refreshCredentialState()
        }
    }
    var customBaseURL: String {
        didSet {
            preferences.set(customBaseURL, forKey: AISettingsKeys.customBaseURL)
            connectionState = .idle
        }
    }
    var customModel: String {
        didSet {
            preferences.set(customModel, forKey: AISettingsKeys.customModel)
            connectionState = .idle
        }
    }
    private(set) var hasStoredKey = false
    private(set) var connectionState = AIConnectionTestState.idle

    private let keyStore: any APIKeyStoring
    private let preferences: UserDefaults
    private let providerResolver: (AIProvider) throws -> any AIProviding

    init(
        provider: AIProvider = .openAI,
        keyStore: any APIKeyStoring,
        aiProvider: any AIProviding,
        preferences: UserDefaults = .standard
    ) {
        self.selectedProvider = provider
        self.customBaseURL = preferences.string(forKey: AISettingsKeys.customBaseURL) ?? ""
        self.customModel = preferences.string(forKey: AISettingsKeys.customModel) ?? ""
        self.keyStore = keyStore
        self.preferences = preferences
        self.providerResolver = { _ in aiProvider }
        refreshCredentialState()
    }

    convenience init() {
        let preferences = UserDefaults.standard
        let factory = AIProviderFactory()
        self.init(
            selectedProvider: AIProviderPreferences.selectedProvider(in: preferences),
            keyStore: APIKeyStore(),
            preferences: preferences,
            providerResolver: { provider in
                let profile = try AIProviderPreferences.profile(for: provider, in: preferences)
                return try factory.makeProvider(profile: profile)
            }
        )
    }

    private init(
        selectedProvider: AIProvider,
        keyStore: any APIKeyStoring,
        preferences: UserDefaults,
        providerResolver: @escaping (AIProvider) throws -> any AIProviding
    ) {
        self.selectedProvider = selectedProvider
        self.customBaseURL = preferences.string(forKey: AISettingsKeys.customBaseURL) ?? ""
        self.customModel = preferences.string(forKey: AISettingsKeys.customModel) ?? ""
        self.keyStore = keyStore
        self.preferences = preferences
        self.providerResolver = providerResolver
        refreshCredentialState()
    }

    var availableProviders: [AIProvider] {
        AIProvider.selectableCases
    }

    var isCustomProvider: Bool {
        selectedProvider == .customOpenAICompatible
    }

    func saveKey() {
        do {
            try keyStore.save(apiKeyDraft, for: selectedProvider)
            apiKeyDraft = ""
            hasStoredKey = true
            connectionState = .idle
        } catch {
            connectionState = .failed(userFacingError(for: error))
        }
    }

    func testConnection() async {
        let draft = apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let credential: String?
        do {
            credential = draft.isEmpty ? try keyStore.load(for: selectedProvider) : draft
        } catch {
            connectionState = .failed(userFacingError(for: error))
            return
        }

        guard let credential, !credential.isEmpty else {
            connectionState = .failed(.ai(.noCredential))
            return
        }

        connectionState = .testing
        do {
            let aiProvider = try providerResolver(selectedProvider)
            try await aiProvider.validateCredential(credential)
            connectionState = .succeeded
        } catch {
            connectionState = .failed(userFacingError(for: error))
        }
    }

    func deleteKey() {
        do {
            try keyStore.delete(for: selectedProvider)
            apiKeyDraft = ""
            hasStoredKey = false
            connectionState = .idle
        } catch {
            connectionState = .failed(userFacingError(for: error))
        }
    }

    private func refreshCredentialState() {
        do {
            hasStoredKey = try keyStore.load(for: selectedProvider) != nil
        } catch {
            hasStoredKey = false
            connectionState = .failed(userFacingError(for: error))
        }
    }

    private func userFacingError(for error: Error) -> UserFacingError {
        .from(error, fallback: .aiSettingsUpdateFailed)
    }
}
