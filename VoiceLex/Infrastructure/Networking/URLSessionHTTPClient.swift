import Foundation
import os
import VoiceLexCore

struct URLSessionHTTPClient: HTTPClient {
    private let session: URLSession
    private let maximumResponseBytes: Int
    private let retryDelay: Duration

    init(
        session: URLSession? = nil,
        configuration: AIConfiguration = .default
    ) {
        self.session = session ?? URLSessionHTTPClient.ephemeralSession(configuration: configuration)
        self.maximumResponseBytes = configuration.maximumResponseBytes
        self.retryDelay = configuration.retryDelay
    }

    func send(_ request: URLRequest) async throws -> HTTPResponse {
        do {
            return try await perform(request)
        } catch let error as URLError where error.code == .timedOut {
            try await Task.sleep(for: retryDelay)
            do {
                return try await perform(request)
            } catch let retryError as URLError where retryError.code == .timedOut {
                throw AIServiceError.timeout
            } catch let retryError as URLError where Self.networkUnavailableCodes.contains(retryError.code) {
                throw AIServiceError.networkUnavailable
            } catch let retryError as URLError where retryError.code == .cancelled {
                throw CancellationError()
            } catch is CancellationError {
                throw CancellationError()
            } catch let retryError as AIServiceError {
                throw retryError
            } catch {
                Self.logUnclassified(error, request: request, afterRetry: true)
                throw AIServiceError.providerRejected
            }
        } catch let error as URLError where Self.networkUnavailableCodes.contains(error.code) {
            throw AIServiceError.networkUnavailable
        } catch let error as URLError where error.code == .cancelled {
            // URLSession reports Swift Task cancellation as URLError(.cancelled), not
            // CancellationError. It is not a provider response, so never map it to
            // .providerRejected (that mislabel hid the real cause of Task 38).
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as AIServiceError {
            throw error
        } catch {
            Self.logUnclassified(error, request: request, afterRetry: false)
            throw AIServiceError.providerRejected
        }
    }

    /// Never logs `request` itself — it carries the Authorization header/API key, redacted
    /// out below via exact match instead. `error`'s own description is untrusted too (a
    /// `URLError` can embed the full failing URL, which for a Custom OpenAI-compatible
    /// endpoint could carry sensitive query parameters), so only the classified `URLError`
    /// code is logged with `.public` privacy; the description stays `.private`.
    private static func logUnclassified(_ error: Error, request: URLRequest, afterRetry: Bool) {
        let code = (error as? URLError).map { String(describing: $0.code) } ?? "n/a"
        let authorization = request.value(forHTTPHeaderField: "Authorization")
        let description = DiagnosticRedaction.scrub(
            String(describing: error),
            knownSecrets: [authorization].compactMap { $0 }
        )
        AppLogger.ai.error(
            "Unclassified HTTP client failure (afterRetry=\(afterRetry, privacy: .public), code=\(code, privacy: .public)): \(description, privacy: .private)"
        )
    }

    private func perform(_ request: URLRequest) async throws -> HTTPResponse {
        let (data, response) = try await session.data(for: request)
        guard data.count <= maximumResponseBytes else {
            throw AIServiceError.responseTooLarge
        }
        guard let response = response as? HTTPURLResponse else {
            throw AIServiceError.malformedResponse
        }
        return HTTPResponse(data: data, statusCode: response.statusCode)
    }

    private static func ephemeralSession(configuration: AIConfiguration) -> URLSession {
        let sessionConfiguration = URLSessionConfiguration.ephemeral
        sessionConfiguration.timeoutIntervalForRequest = configuration.requestTimeout
        sessionConfiguration.timeoutIntervalForResource = configuration.resourceTimeout
        sessionConfiguration.waitsForConnectivity = false
        sessionConfiguration.urlCache = nil
        return URLSession(configuration: sessionConfiguration)
    }

    private static let networkUnavailableCodes: Set<URLError.Code> = [
        .notConnectedToInternet,
        .networkConnectionLost,
        .cannotFindHost,
        .cannotConnectToHost,
        .dnsLookupFailed
    ]
}
