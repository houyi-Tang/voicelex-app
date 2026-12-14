import XCTest
import VoiceLexCore
@testable import VoiceLex

final class URLSessionHTTPClientTests: XCTestCase {
    /// Task 38: URLSession reports Swift Task cancellation as `URLError(.cancelled)` (-999).
    /// That must surface as cancellation, never as `AIServiceError.providerRejected`.
    @MainActor
    func testCancelledRequestIsReportedAsCancellationNotProviderRejection() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [NeverRespondingURLProtocol.self]
        let client = URLSessionHTTPClient(session: URLSession(configuration: configuration))
        let request = URLRequest(url: try XCTUnwrap(URL(string: "https://example.invalid/chat")))

        let send = Task { try await client.send(request) }
        try await Task.sleep(for: .milliseconds(50))
        send.cancel()

        do {
            _ = try await send.value
            XCTFail("A request that never responds cannot succeed")
        } catch is CancellationError {
            // Expected.
        } catch {
            XCTFail("Expected CancellationError, got \(error)")
        }
    }
}

/// Accepts every request and never answers, so the only way out is cancellation.
private nonisolated final class NeverRespondingURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {}
    override func stopLoading() {}
}
