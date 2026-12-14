import XCTest
@testable import VoiceLex

final class KeychainSecureStoreTests: XCTestCase {
    private var store: KeychainSecureStore!
    private var account: String!

    override func setUp() {
        super.setUp()
        store = KeychainSecureStore(service: "com.howietang.VoiceLex.tests.\(UUID().uuidString)")
        account = "openAI"
    }

    override func tearDownWithError() throws {
        try store.delete(account: account)
        store = nil
        account = nil
        try super.tearDownWithError()
    }

    func testSaveAndLoadRoundTrip() throws {
        let value = Data("first-key".utf8)

        try store.save(value, account: account)

        XCTAssertEqual(try store.load(account: account), value)
    }

    func testSaveOverwritesExistingValue() throws {
        try store.save(Data("first-key".utf8), account: account)

        let replacement = Data("replacement-key".utf8)
        try store.save(replacement, account: account)

        XCTAssertEqual(try store.load(account: account), replacement)
    }

    func testDeleteRemovesValue() throws {
        try store.save(Data("temporary-key".utf8), account: account)

        try store.delete(account: account)

        XCTAssertNil(try store.load(account: account))
    }

    func testDeleteWhenAbsentIsIdempotent() throws {
        XCTAssertNoThrow(try store.delete(account: account))
        XCTAssertNil(try store.load(account: account))
    }
}
