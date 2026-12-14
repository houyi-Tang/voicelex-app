import Foundation
import VoiceLexCore

actor MockHTTPClient: HTTPClient {
    private var result: Result<HTTPResponse, AIServiceError>
    private(set) var lastRequest: URLRequest?

    init(result: Result<HTTPResponse, AIServiceError>) {
        self.result = result
    }

    func setResult(_ result: Result<HTTPResponse, AIServiceError>) {
        self.result = result
    }

    func send(_ request: URLRequest) async throws -> HTTPResponse {
        lastRequest = request
        return try result.get()
    }
}
