public protocol DictionaryProviding: Sendable {
    func contains(_ word: String) async -> Bool
    func lookup(_ word: String) async throws -> DictionaryEntry?
    func search(prefix: String, limit: Int) async -> [DictionaryEntry]
}
