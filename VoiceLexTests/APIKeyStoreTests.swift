import XCTest
import VoiceLexCore
@testable import VoiceLex

final class APIKeyStoreTests: XCTestCase {
    func testMockStoreSavesLoadsAndDeletesProviderKey() throws {
        let store = APIKeyStore(secureStore: MockSecureStore())

        try store.save("  secret-key  ", for: .openAI)
        XCTAssertEqual(try store.load(for: .openAI), "secret-key")

        try store.delete(for: .openAI)
        XCTAssertNil(try store.load(for: .openAI))
    }

    func testProviderKeysUseSeparateAccounts() throws {
        let store = APIKeyStore(secureStore: MockSecureStore())

        try store.save("openai-key", for: .openAI)
        try store.save("anthropic-key", for: .anthropic)

        XCTAssertEqual(try store.load(for: .openAI), "openai-key")
        XCTAssertEqual(try store.load(for: .anthropic), "anthropic-key")
    }

    func testKeychainCRUD() throws {
        let service = "com.howietang.VoiceLex.tests.\(UUID().uuidString)"
        let store = APIKeyStore(secureStore: KeychainSecureStore(service: service))
        defer { try? store.delete(for: .openAI) }

        XCTAssertNil(try store.load(for: .openAI))
        try store.save("keychain-secret", for: .openAI)
        XCTAssertEqual(try store.load(for: .openAI), "keychain-secret")
        try store.delete(for: .openAI)
        XCTAssertNil(try store.load(for: .openAI))
    }
}
