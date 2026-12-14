import Foundation

nonisolated final class MockSecureStore: SecureStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: Data] = [:]
    var error: Error?

    func save(_ value: Data, account: String) throws {
        lock.lock()
        defer { lock.unlock() }
        if let error { throw error }
        values[account] = value
    }

    func load(account: String) throws -> Data? {
        lock.lock()
        defer { lock.unlock() }
        if let error { throw error }
        return values[account]
    }

    func delete(account: String) throws {
        lock.lock()
        defer { lock.unlock() }
        if let error { throw error }
        values.removeValue(forKey: account)
    }
}
