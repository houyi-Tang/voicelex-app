import Foundation

/// Diagnostic summary of an untrusted provider error response body, produced by
/// `DiagnosticRedaction`. See that type for the privacy contract:
/// `bodyBytes`/`shape`/`hasType`/`hasCode`/`hasParam`/`hasMessage` are structural metadata
/// only and are safe to log with `.public` privacy; `redactedDetail` must always be logged
/// with `.private` privacy.
public struct ProviderErrorDiagnostics: Sendable, Equatable {
    public let bodyBytes: Int
    public let shape: String
    public let hasType: Bool
    public let hasCode: Bool
    public let hasParam: Bool
    public let hasMessage: Bool
    public let redactedDetail: String
}
