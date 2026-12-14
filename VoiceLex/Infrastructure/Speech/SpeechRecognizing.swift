@preconcurrency import AVFAudio
import Foundation

/// Deviates from the CLAUDE.md sketch: `start()` returns a stream of results (partial +
/// final) instead of `finish()` returning one bulk result, because SpeechAnalyzer/
/// SpeechTranscriber emit progressive (volatile) results continuously, not a single
/// end-of-utterance value. `finish()` now just signals end-of-input and flushes the last result.
protocol SpeechRecognizing: Sendable {
    @discardableResult
    func prepare(locale: Locale) async throws -> AVAudioFormat?
    func start() async throws -> AsyncStream<SpeechRecognitionResult>
    func append(_ buffer: AVAudioPCMBuffer) async throws
    func finish() async throws
    func cancel() async
}
