import Foundation
import VoiceLexCore

nonisolated struct APIKeyStore: APIKeyStoring {
    private let secureStore: any SecureStoring

    init(secureStore: any SecureStoring = KeychainSecureStore()) {
        self.secureStore = secureStore
    }

    func save(_ key: String, for provider: AIProvider) throws {
        let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty, let data = trimmedKey.data(using: .utf8) else {
            throw AIServiceError.noCredential
        }
        try secureStore.save(data, account: provider.rawValue)
    }

    func load(for provider: AIProvider) throws -> String? {
        guard let data = try secureStore.load(account: provider.rawValue),
              let key = String(data: data, encoding: .utf8) else {
            return nil
        }
        return key
    }

    func delete(for provider: AIProvider) throws {
        try secureStore.delete(account: provider.rawValue)
    }
}
