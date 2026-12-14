@preconcurrency import AVFAudio
import Foundation

/// Lets ViewModel/UI logic be exercised in tests and SwiftUI previews without a device,
/// per CLAUDE.md's "every module must be testable without a device" rule.
///
/// `finish()` can be gated so tests can reproduce results racing in while it's still in
/// flight (PR #5 review, P1: a late result used to make `ReadingSessionViewModel`'s old
/// `state == .processing` restart guard fail permanently). It also does NOT eagerly close
/// the result stream on `finish()` — mirroring `AppleSpeechAnalyzerService.finish()`, which
/// deliberately leaves `resultsTask` running because the real API's finalization timing
/// isn't documented — so tests can reproduce a *stale* result arriving after a new
/// generation has already started (PR #5 review, round 2).
actor MockSpeechRecognizer: SpeechRecognizing {
    private var continuationsByGeneration: [Int: AsyncStream<SpeechRecognitionResult>.Continuation] = [:]
    private var finishGate: CheckedContinuation<Void, Never>?
    private(set) var startCallCount = 0
    private var shouldGateFinish = false
    private var shouldFailPrepare = false

    func prepare(locale: Locale) async throws -> AVAudioFormat? {
        if shouldFailPrepare {
            throw AppError.speechRecognizerUnavailable
        }
        return nil
    }

    func start() async throws -> AsyncStream<SpeechRecognitionResult> {
        startCallCount += 1
        let (stream, continuation) = AsyncStream<SpeechRecognitionResult>.makeStream()
        continuationsByGeneration[startCallCount] = continuation
        return stream
    }

    private(set) var appendedBufferCount = 0

    nonisolated func append(_ buffer: AVAudioPCMBuffer) async throws {
        await recordAppendedBuffer()
    }

    private func recordAppendedBuffer() {
        appendedBufferCount += 1
    }

    func finish() async throws {
        if shouldGateFinish {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                finishGate = continuation
            }
        }
        // Deliberately does not finish the result stream — see the type doc above.
    }

    func cancel() async {
        finishGate?.resume()
        finishGate = nil
        for continuation in continuationsByGeneration.values {
            continuation.finish()
        }
        continuationsByGeneration.removeAll()
    }

    /// Test hook: configure whether `finish()` should suspend until `releaseFinish()`.
    func setShouldGateFinish(_ value: Bool) {
        shouldGateFinish = value
    }

    /// Test hook: make the next `prepare(locale:)` call throw, simulating a recognizer-side
    /// restart failure (PR #7 round-2 review, P1).
    func setShouldFailPrepare(_ value: Bool) {
        shouldFailPrepare = value
    }

    /// Test hook: deliver a result on a stream. Defaults to the most recently started one;
    /// pass `generation` to target an earlier (possibly abandoned) one instead, to simulate a
    /// stale/late-arriving result.
    func deliverResult(_ result: SpeechRecognitionResult, generation: Int? = nil) {
        continuationsByGeneration[generation ?? startCallCount]?.yield(result)
    }

    /// Test hook: let a `finish()` call that's suspended on `shouldGateFinish` return.
    func releaseFinish() {
        finishGate?.resume()
        finishGate = nil
    }
}
