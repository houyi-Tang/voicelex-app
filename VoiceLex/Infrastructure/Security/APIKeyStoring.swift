import VoiceLexCore

nonisolated protocol APIKeyStoring: Sendable {
    func save(_ key: String, for provider: AIProvider) throws
    func load(for provider: AIProvider) throws -> String?
    func delete(for provider: AIProvider) throws
}
