import Foundation

/// Scrubs untrusted provider error responses (HTTP bodies) and network error descriptions
/// before they are written to the unified log. Provider text is not trusted input — in
/// particular the Custom OpenAI-compatible provider controls every field of both the response
/// body and the request URL, and can echo request content or its own secrets back in an
/// error. There is no shape or pattern that reliably identifies "this token is a credential"
/// across arbitrary providers, so shape-based redaction alone is not a safety guarantee.
///
/// The safe split, matching this project's absolute "API keys never enter logs" rule:
/// - `ProviderErrorDiagnostics.bodyBytes`/`shape`/`hasType`/`hasCode`/`hasParam`/`hasMessage`
///   are structural metadata only (presence and size, never content) and are safe to log
///   with `.public` privacy.
/// - `redactedDetail` still contains provider-controlled free text and must always be logged
///   with `.private` privacy at the call site — never `.public`. The known request secret
///   (the API key actually used for the failing request) is redacted from it as a defense in
///   depth on top of that privacy classification, exact-match rather than shape-based, so it
///   is removed regardless of the credential's format.
public enum DiagnosticRedaction {
    private static let maxFieldCharacters = 120
    private static let maxFallbackCharacters = 300
    private static let truncationMarker = "…(truncated)"

    /// - Parameter knownSecrets: exact request secrets (e.g. the API key used for this
    ///   request) to redact from every field, regardless of format/punctuation.
    public static func diagnostics(
        forErrorBody data: Data,
        knownSecrets: [String] = []
    ) -> ProviderErrorDiagnostics {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return fallback(data: data, shape: "unparseable", knownSecrets: knownSecrets)
        }
        let errorObject = (object["error"] as? [String: Any]) ?? object
        let type = errorObject["type"] as? String
        let code = (errorObject["code"] as? String) ?? (errorObject["code"] as? Int).map(String.init)
        let param = errorObject["param"] as? String
        let message = errorObject["message"] as? String

        var fields: [String] = []
        if let type { fields.append("type=\(field(type, knownSecrets: knownSecrets))") }
        if let code { fields.append("code=\(field(code, knownSecrets: knownSecrets))") }
        if let param { fields.append("param=\(field(param, knownSecrets: knownSecrets))") }
        if let message { fields.append("message=\(field(message, knownSecrets: knownSecrets))") }

        // Valid JSON, but not the `{"error": {...}}`/flat OpenAI-style shape this parses for
        // (e.g. `{"error":"upstream rejected request"}` or `{"detail":"bad gateway"}` from a
        // proxy/WAF/custom provider) — fall back to a redacted whole-body preview rather than
        // silently losing the only diagnostic content available.
        guard !fields.isEmpty else {
            return fallback(data: data, shape: "unrecognized-json", knownSecrets: knownSecrets)
        }

        return ProviderErrorDiagnostics(
            bodyBytes: data.count,
            shape: "structured",
            hasType: type != nil,
            hasCode: code != nil,
            hasParam: param != nil,
            hasMessage: message != nil,
            redactedDetail: fields.joined(separator: " ")
        )
    }

    /// Scrubs a single untrusted free-text value (e.g. a `URLError` description) for
    /// diagnostic logging. Callers must still log the result with `.private` privacy.
    public static func scrub(_ text: String, knownSecrets: [String] = []) -> String {
        field(text, knownSecrets: knownSecrets)
    }

    private static func fallback(
        data: Data,
        shape: String,
        knownSecrets: [String]
    ) -> ProviderErrorDiagnostics {
        let text = String(decoding: data, as: UTF8.self)
        return ProviderErrorDiagnostics(
            bodyBytes: data.count,
            shape: shape,
            hasType: false,
            hasCode: false,
            hasParam: false,
            hasMessage: false,
            redactedDetail: field(text, knownSecrets: knownSecrets, maxCharacters: maxFallbackCharacters)
        )
    }

    private static func field(
        _ text: String,
        knownSecrets: [String],
        maxCharacters: Int = maxFieldCharacters
    ) -> String {
        var result = text
        for secret in knownSecrets where !secret.isEmpty {
            result = result.replacingOccurrences(of: secret, with: "<redacted>")
        }
        result = redactShapedSubstrings(result)
        guard result.count > maxCharacters else { return result }
        return String(result.prefix(maxCharacters)) + truncationMarker
    }

    /// Best-effort defense in depth for secrets *not* known to the caller (e.g. a secret
    /// belonging to the provider itself). Not a substitute for `.private` logging — arbitrary
    /// custom-provider credential formats can slip past shape matching.
    private static func redactShapedSubstrings(_ text: String) -> String {
        var result = text
        for pattern in shapePatterns {
            result = result.replacingOccurrences(of: pattern, with: "<redacted>", options: .regularExpression)
        }
        return result
    }

    private static let shapePatterns: [String] = [
        #"https?://\S+"#,
        #"(?i)bearer\s+\S+"#,
        #"[A-Za-z0-9_-]{20,}"#
    ]
}
