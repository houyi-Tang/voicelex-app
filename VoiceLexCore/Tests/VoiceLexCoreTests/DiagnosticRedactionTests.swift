import XCTest
@testable import VoiceLexCore

final class DiagnosticRedactionTests: XCTestCase {
    func testDiagnosticsExposeOnlyStructuralMetadataAsFlags() {
        let body = Data(
            #"{"error":{"type":"invalid_request_error","code":"model_not_found","param":"model","message":"not found"}}"#.utf8
        )

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body)

        XCTAssertEqual(diagnostics.bodyBytes, body.count)
        XCTAssertEqual(diagnostics.shape, "structured")
        XCTAssertTrue(diagnostics.hasType)
        XCTAssertTrue(diagnostics.hasCode)
        XCTAssertTrue(diagnostics.hasParam)
        XCTAssertTrue(diagnostics.hasMessage)
    }

    /// Plain-text/HTML bodies (a proxy/WAF error page, not JSON at all) are common for
    /// misconfigured custom endpoints. Losing the body preview entirely here would put Task
    /// 20 back where it started, so a bounded, redacted whole-body preview is kept in
    /// `redactedDetail` — callers must still log it with `.private`, never `.public`.
    func testUnparseableBodyStillPreservesABoundedRedactedPreview() {
        let body = Data("<html>upstream gateway timeout, retry later</html>".utf8)

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body)

        XCTAssertEqual(diagnostics.shape, "unparseable")
        XCTAssertEqual(diagnostics.bodyBytes, body.count)
        XCTAssertTrue(diagnostics.redactedDetail.contains("upstream gateway timeout"))
        XCTAssertFalse(diagnostics.hasType)
        XCTAssertFalse(diagnostics.hasMessage)
    }

    /// Valid JSON that isn't the `{"error": {...}}`/flat OpenAI-style shape (e.g. a proxy
    /// returning `{"error":"..."}` as a bare string, or `{"detail":"..."}`) previously lost
    /// all diagnostic content too — same fallback-preview fix as the non-JSON case.
    func testUnrecognizedJSONErrorStringShapeStillPreservesABoundedRedactedPreview() {
        let body = Data(#"{"error":"upstream rejected request"}"#.utf8)

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body)

        XCTAssertEqual(diagnostics.shape, "unrecognized-json")
        XCTAssertTrue(diagnostics.redactedDetail.contains("upstream rejected request"))
        XCTAssertFalse(diagnostics.hasMessage)
    }

    func testUnrecognizedJSONDetailShapeStillPreservesABoundedRedactedPreview() {
        let body = Data(#"{"detail":"bad gateway"}"#.utf8)

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body)

        XCTAssertEqual(diagnostics.shape, "unrecognized-json")
        XCTAssertTrue(diagnostics.redactedDetail.contains("bad gateway"))
    }

    func testFallbackPreviewRedactsKnownSecretRegardlessOfShape() {
        let customKey = "abc.123$xyz"
        let body = Data("upstream rejected request, bad key \(customKey) supplied".utf8)

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body, knownSecrets: [customKey])

        XCTAssertEqual(diagnostics.shape, "unparseable")
        XCTAssertFalse(diagnostics.redactedDetail.contains(customKey))
        XCTAssertTrue(diagnostics.redactedDetail.contains("<redacted>"))
    }

    func testFallbackPreviewIsLengthBoundedOnACharacterBoundaryForCJKText() {
        let cjkText = String(repeating: "这是一段用于测试多字节截断边界的中文文本。", count: 20)
        XCTAssertGreaterThan(cjkText.count, 300)
        let body = Data(cjkText.utf8)

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body)

        XCTAssertEqual(diagnostics.shape, "unparseable")
        XCTAssertTrue(diagnostics.redactedDetail.contains("…(truncated)"))
        let prefixBeforeMarker = String(diagnostics.redactedDetail.dropLast("…(truncated)".count))
        XCTAssertEqual(prefixBeforeMarker.count, 300)
        XCTAssertEqual(prefixBeforeMarker, String(cjkText.prefix(300)))
    }

    /// A short, punctuation-bearing key (dots/dollar sign, no length-20+ run) is exactly the
    /// shape that a pattern-based-only redactor misses. Exact-match redaction against the
    /// known request secret must still catch it in every field, regardless of format.
    func testKnownSecretIsRedactedFromEveryFieldRegardlessOfFormat() {
        let customKey = "abc.123$xyz"
        let body = Data(
            """
            {"error":{"type":"\(customKey)","code":"\(customKey)","param":"\(customKey)","message":"bad api_key \(customKey) supplied"}}
            """.utf8
        )

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body, knownSecrets: [customKey])

        XCTAssertFalse(diagnostics.redactedDetail.contains(customKey))
        // A distinguishing fragment must also be gone, not just the substring the test
        // happens to search for verbatim — proves genuine substring removal, not a
        // truncation-boundary coincidence.
        XCTAssertFalse(diagnostics.redactedDetail.contains("123$xyz"))
        XCTAssertTrue(diagnostics.redactedDetail.contains("<redacted>"))
    }

    func testShapeHeuristicRedactsUnknownLongTokenBearerAndURL() {
        let body = Data(
            #"{"error":{"message":"Authorization: Bearer sk-abcdefghijklmnopqrstuvwxyz0123456789 rejected, see https://provider.example/errors?trace=abcdefghijklmnopqrstuvwxyz for details"}}"#.utf8
        )

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body)

        XCTAssertFalse(diagnostics.redactedDetail.contains("sk-abcdefghijklmnopqrstuvwxyz0123456789"))
        XCTAssertFalse(diagnostics.redactedDetail.contains("provider.example"))
    }

    func testEachFieldIsIndependentlyLengthBoundedOnACharacterBoundary() {
        let cjkMessage = String(repeating: "这是一段用于测试多字节截断边界的中文文本。", count: 20)
        XCTAssertGreaterThan(cjkMessage.count, 120)
        let body = try! JSONSerialization.data(withJSONObject: ["error": ["message": cjkMessage]])

        let diagnostics = DiagnosticRedaction.diagnostics(forErrorBody: body)

        XCTAssertTrue(diagnostics.redactedDetail.contains("…(truncated)"))
        let messageValue = diagnostics.redactedDetail.replacingOccurrences(of: "message=", with: "")
        let prefixBeforeMarker = String(messageValue.dropLast("…(truncated)".count))
        XCTAssertEqual(prefixBeforeMarker.count, 120)
        XCTAssertEqual(prefixBeforeMarker, String(cjkMessage.prefix(120)))
    }

    func testScrubAppliesSameGuaranteesToFreeformNetworkErrorText() {
        let authorizationValue = "Bearer sk-live-abcxyz"
        let description = "unsupported URL https://custom.example/v1?key=abc.123$xyz (Authorization: \(authorizationValue))"

        let scrubbed = DiagnosticRedaction.scrub(description, knownSecrets: [authorizationValue, "abc.123$xyz"])

        XCTAssertFalse(scrubbed.contains(authorizationValue))
        XCTAssertFalse(scrubbed.contains("abc.123$xyz"))
        XCTAssertFalse(scrubbed.contains("custom.example"))
    }
}
