@preconcurrency import AVFAudio
import Foundation
import os
import Speech

/// Wraps iOS 26's `SpeechAnalyzer` + `SpeechTranscriber`.
/// Asset-lifecycle signatures are verified against the installed iPhoneOS26.5 SDK swiftinterface.
actor AppleSpeechAnalyzerService: SpeechRecognizing {
    private var transcriber: SpeechTranscriber?
    private var analyzer: SpeechAnalyzer?
    private var audioFormat: AVAudioFormat?
    private var inputContinuation: AsyncStream<AnalyzerInput>.Continuation?
    private var analyzerTask: Task<Void, Never>?
    private var resultsTask: Task<Void, Never>?
    private let assetManager: SpeechAssetInventoryManager
    private var prepareCount = 0
    private var startCount = 0

    init(assetManager: SpeechAssetInventoryManager = .shared) {
        self.assetManager = assetManager
    }

    @discardableResult
    func prepare(locale: Locale) async throws -> AVAudioFormat? {
        guard SpeechTranscriber.isAvailable else {
            throw AppError.speechRecognizerUnavailable
        }

        let resolvedLocale = await SpeechTranscriber.supportedLocale(equivalentTo: locale) ?? locale
        let transcriber = SpeechTranscriber(locale: resolvedLocale, preset: .progressiveTranscription)
        prepareCount += 1
        AppLogger.speech.info(
            "Preparing SpeechAnalyzer #\(self.prepareCount, privacy: .public) for \(resolvedLocale.identifier, privacy: .public)"
        )

        try await assetManager.ensureAssets(for: transcriber, locale: resolvedLocale)
        self.transcriber = transcriber

        let options = SpeechAnalyzer.Options(
            priority: .userInitiated,
            modelRetention: .lingering
        )
        let analyzer = SpeechAnalyzer(modules: [transcriber], options: options)
        self.analyzer = analyzer

        let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber])
        self.audioFormat = format
        try await analyzer.prepareToAnalyze(in: format)
        AppLogger.speech.info(
            "SpeechAnalyzer #\(self.prepareCount, privacy: .public) ready for \(resolvedLocale.identifier, privacy: .public)"
        )
        return format
    }

    func start() async throws -> AsyncStream<SpeechRecognitionResult> {
        guard let analyzer, let transcriber else {
            throw AppError.speechRecognizerUnavailable
        }
        startCount += 1
        let currentStart = startCount
        AppLogger.speech.info("Starting SpeechAnalyzer stream #\(currentStart, privacy: .public)")

        let (inputStream, inputContinuation) = AsyncStream<AnalyzerInput>.makeStream()
        self.inputContinuation = inputContinuation

        analyzerTask = Task {
            do {
                try await analyzer.start(inputSequence: inputStream)
            } catch is CancellationError {
                AppLogger.speech.debug(
                    "SpeechAnalyzer input stream #\(currentStart, privacy: .public) cancelled"
                )
            } catch {
                AppLogger.speech.error(
                    "SpeechAnalyzer input stream #\(currentStart, privacy: .public) ended: \(String(describing: error), privacy: .public)"
                )
            }
        }

        let (outputStream, outputContinuation) = AsyncStream<SpeechRecognitionResult>.makeStream()
        resultsTask = Task {
            do {
                for try await result in transcriber.results {
                    outputContinuation.yield(
                        SpeechRecognitionResult(
                            text: String(result.text.characters),
                            alternatives: result.alternatives.map { String($0.characters) },
                            isFinal: result.isFinal
                        )
                    )
                }
            } catch is CancellationError {
                AppLogger.speech.debug(
                    "Transcriber results stream #\(currentStart, privacy: .public) cancelled"
                )
            } catch {
                AppLogger.speech.error(
                    "Transcriber results stream #\(currentStart, privacy: .public) ended: \(String(describing: error), privacy: .public)"
                )
            }
            outputContinuation.finish()
        }

        return outputStream
    }

    nonisolated func append(_ buffer: AVAudioPCMBuffer) async throws {
        await appendTransferredBuffer(SpeechAudioBufferTransfer(buffer))
    }

    private func appendTransferredBuffer(_ transfer: SpeechAudioBufferTransfer) {
        inputContinuation?.yield(AnalyzerInput(buffer: transfer.buffer))
    }

    func finish() async throws {
        AppLogger.speech.info("Finalizing SpeechAnalyzer stream #\(self.startCount, privacy: .public)")
        inputContinuation?.finish()
        inputContinuation = nil
        try await analyzer?.finalizeAndFinishThroughEndOfInput()
        analyzerTask?.cancel()
        analyzerTask = nil
        // Deliberately NOT cancelling resultsTask here: the caller (ReadingSessionViewModel)
        // is still consuming the output stream and expects the final `isFinal` result to
        // arrive before starting the next utterance. Cancelling immediately after
        // finalizeAndFinishThroughEndOfInput() risks racing that delivery. `resultsTask`
        // finishes on its own once `transcriber.results` ends and is replaced (not leaked)
        // the next time `start()` runs.
    }

    func cancel() async {
        AppLogger.speech.info("Cancelling SpeechAnalyzer stream #\(self.startCount, privacy: .public)")
        inputContinuation?.finish()
        inputContinuation = nil
        await analyzer?.cancelAndFinishNow()
        analyzerTask?.cancel()
        resultsTask?.cancel()
        analyzerTask = nil
        resultsTask = nil
        analyzer = nil
        transcriber = nil
    }
}
