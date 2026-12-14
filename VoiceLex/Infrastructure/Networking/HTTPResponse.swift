import Foundation
import VoiceLexCore

struct HTTPResponse: Sendable {
    let data: Data
    let statusCode: Int
}

extension HTTPResponse {
    /// - Parameter knownSecrets: exact request secrets (the API key used for this request)
    ///   to redact from every field regardless of format. See `ProviderErrorDiagnostics` —
    ///   only its `bodyBytes`/`shape`/`has*` flags are safe to log with `.public` privacy;
    ///   `redactedDetail` must always be logged with `.private`.
    func errorDiagnostics(knownSecrets: [String] = []) -> ProviderErrorDiagnostics {
        DiagnosticRedaction.diagnostics(forErrorBody: data, knownSecrets: knownSecrets)
    }
}
