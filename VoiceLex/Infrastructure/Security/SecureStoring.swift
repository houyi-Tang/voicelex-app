import Foundation

nonisolated protocol SecureStoring: Sendable {
    func save(_ value: Data, account: String) throws
    func load(account: String) throws -> Data?
    func delete(account: String) throws
}
