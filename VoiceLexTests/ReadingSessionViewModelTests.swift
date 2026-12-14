@preconcurrency import AVFAudio
import Speech
import XCTest
import VoiceLexCore
@testable import VoiceLex

@MainActor
final class ReadingSessionViewModelTests: XCTestCase {
    private func makeAudioBuffer(voiced: Bool, milliseconds: Double = 50, sampleRate: Double = 16000) -> AVAudioPCMBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let frames = AVAudioFrameCount(sampleRate * milliseconds / 1000)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let samples = buffer.floatChannelData![0]
        for i in 0..<Int(frames) { samples[i] = voiced ? 0.5 : 0 }
        return buffer
    }

    func testReadySpeechAssetsSkipPreparingStateAndDuplicatePreparation() async throws {
        let assetPreparer = MockSpeechAssetPreparer(isReady: true)
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            speechAssetPreparer: assetPreparer,
            dictionary: StubDictionaryProvider()
        )
        let generation = viewModel.beginSessionStartRequest()

        let shouldContinue = try await viewModel.prepareSpeechRecognitionIfNeeded(for: generation)

        XCTAssertTrue(shouldContinue)
        XCTAssertEqual(viewModel.state, .idle)
        let callCount = await assetPreparer.prepareCallCount
        XCTAssertEqual(callCount, 0)
    }

    func testMissingProductionDictionaryEntersTypedRecoverableErrorBeforePermissions() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: FailingDictionaryProvider(error: .resourceMissing)
        )

        await viewModel.startSession()

        XCTAssertEqual(
            viewModel.state,
            .recoverableError(.dictionaryResourceMissing)
        )
    }

    func testStartSessionAcceptsPermissionCallbacksFromBackgroundQueue() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            speechAssetPreparer: MockSpeechAssetPreparer(isReady: true),
            dictionary: StubDictionaryProvider(),
            audioCapture: AudioCaptureService(engine: ReadingSessionMockAudioEngine()),
            audioSession: AudioSessionController(session: ReadingSessionMockAudioSession()),
            permissionRequester: SystemVoicePermissionRequester(
                requestMicrophone: { complete in DispatchQueue.global().async { complete(true) } },
                requestSpeech: { complete in DispatchQueue.global().async { complete(.authorized) } }
            )
        )

        await viewModel.startSession()

        XCTAssertEqual(viewModel.state, .listening)
        XCTAssertTrue(viewModel.isSessionActive)
        await viewModel.stopSession()
    }

    func testStartSessionReportsDeniedSpeechPermissionWithoutStartingCapture() async {
        let systemSession = ReadingSessionMockAudioSession()
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            audioSession: AudioSessionController(session: systemSession),
            permissionRequester: SystemVoicePermissionRequester(
                requestMicrophone: { complete in complete(true) },
                requestSpeech: { complete in DispatchQueue.global().async { complete(.denied) } }
            )
        )

        await viewModel.startSession()

        XCTAssertEqual(viewModel.state, .recoverableError(.speechPermissionDenied))
        XCTAssertFalse(viewModel.isSessionActive)
        XCTAssertEqual(systemSession.activateCallCount, 0)
    }

    func testUnavailableSpeechAssetsShowPreparingStateUntilReady() async throws {
        let assetPreparer = MockSpeechAssetPreparer(
            preparationDelay: .milliseconds(100)
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            speechAssetPreparer: assetPreparer,
            dictionary: StubDictionaryProvider()
        )
        let generation = viewModel.beginSessionStartRequest()

        let preparation = Task {
            try await viewModel.prepareSpeechRecognitionIfNeeded(for: generation)
        }
        for _ in 0..<100 where viewModel.state != .preparingSpeechRecognition {
            await Task.yield()
        }

        XCTAssertEqual(viewModel.state, .preparingSpeechRecognition)
        let firstPreparationShouldContinue = try await preparation.value
        let reusedPreparationShouldContinue = try await viewModel.prepareSpeechRecognitionIfNeeded(
            for: generation
        )
        XCTAssertTrue(firstPreparationShouldContinue)
        XCTAssertTrue(reusedPreparationShouldContinue)

        let callCount = await assetPreparer.prepareCallCount
        XCTAssertEqual(callCount, 1, "Once ready, subsequent session starts must reuse the prepared assets")
    }

    func testSpeechAssetPreparationFailureRemainsTypedForRecoverableUI() async {
        let expectedError = AppError.speechModelPreparationFailed("offline")
        let assetPreparer = MockSpeechAssetPreparer(preparationError: expectedError)
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            speechAssetPreparer: assetPreparer,
            dictionary: StubDictionaryProvider()
        )
        let generation = viewModel.beginSessionStartRequest()

        do {
            _ = try await viewModel.prepareSpeechRecognitionIfNeeded(for: generation)
            XCTFail("Expected proactive preparation to fail")
        } catch let error as AppError {
            XCTAssertEqual(error, expectedError)
        } catch {
            XCTFail("Expected AppError, got \(error)")
        }
        XCTAssertEqual(viewModel.state, .preparingSpeechRecognition)
    }

    func testCancelDuringSpeechAssetPreparationReturnsIdleAndStopsSessionStart() async throws {
        let assetPreparer = MockSpeechAssetPreparer(
            preparationDelay: .milliseconds(100)
        )
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            speechAssetPreparer: assetPreparer,
            dictionary: StubDictionaryProvider()
        )
        let generation = viewModel.beginSessionStartRequest()

        let preparation = Task {
            try await viewModel.prepareSpeechRecognitionIfNeeded(for: generation)
        }
        for _ in 0..<100 where viewModel.state != .preparingSpeechRecognition {
            await Task.yield()
        }
        XCTAssertEqual(viewModel.state, .preparingSpeechRecognition)

        await viewModel.stopSession()
        let shouldContinueStarting = try await preparation.value

        XCTAssertFalse(shouldContinueStarting)
        XCTAssertEqual(viewModel.state, .idle)
        let recognizerStartCount = await recognizer.startCallCount
        XCTAssertEqual(recognizerStartCount, 0)
    }

    /// PR #7 round-2 review, P2 (ViewModel-level coverage requested alongside the
    /// `PreRollAudioBuffer` unit tests): idle silence must never reach the recognizer, and
    /// once speech starts, the buffered lead-in should flush ahead of the live audio.
    func testIdleSilenceIsNotForwardedAndLeadInFlushesOnSpeechStart() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(recognizer: recognizer, dictionary: StubDictionaryProvider())
        let detector = VoiceActivityDetector(configuration: .auto)

        try await viewModel.beginUtteranceRecognition()

        for _ in 0..<5 {
            await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        }
        let appendedDuringSilence = await recognizer.appendedBufferCount
        XCTAssertEqual(appendedDuringSilence, 0, "Idle silence must not be streamed to the recognizer")

        // 4×50ms voiced buffers crosses VoiceActivityConfiguration.auto's 150ms start threshold.
        for _ in 0..<4 {
            await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        }
        let appendedAfterSpeechStart = await recognizer.appendedBufferCount
        XCTAssertGreaterThan(
            appendedAfterSpeechStart, 0,
            "Once speech starts, the buffered lead-in plus live audio should reach the recognizer"
        )
    }

    /// PR #7 round-2 review, P1: a recognizer-side restart failure only set
    /// `.recoverableError`/`isSessionActive = false` — it never stopped `audioCapture`, so a
    /// retry could hit `AudioCaptureService.installTap` on an already-tapped bus (process
    /// termination). `enterRecoverableError()` now stops capture too. This test covers the
    /// ViewModel-level state consistency; `AudioCaptureServiceTests.testRepeatedStartWithoutStopDoesNotDoubleInstallTap`
    /// covers the actual tap-safety mechanism `AudioCaptureService.start()` now has as a
    /// second line of defense (the ViewModel's `audioCapture` isn't injectable, so the full
    /// success→restart-failure→retry round-trip isn't reproducible against a mock here).
    func testRestartFailureEntersRecoverableErrorAndMarksSessionInactive() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(recognizer: recognizer, dictionary: StubDictionaryProvider())

        try await viewModel.beginUtteranceRecognition() // succeeds
        viewModel.isSessionActive = true

        await recognizer.setShouldFailPrepare(true) // the *next* prepare() throws
        await viewModel.finishUtteranceAndRestart() // finish() succeeds, then the restart's prepare() fails

        guard case .recoverableError = viewModel.state else {
            return XCTFail("Expected .recoverableError after a failed restart, got \(viewModel.state)")
        }
        XCTAssertFalse(viewModel.isSessionActive, "A failed restart must not leave the session marked active")
    }

    /// PR #7 round-3 review, P1: `prepare()` throws before `beginUtteranceRecognition()` ever
    /// touches `currentUtteranceGeneration`, so a failed restart used to leave the *previous*
    /// generation's consumer task alive and still "current". A late final result on that old
    /// stream then ran `handleRecognition()` and overwrote `.recoverableError` with
    /// `.resolved`/`.listening`. `enterRecoverableError()` now cancels the task and bumps the
    /// generation itself, so the stale result must be dropped instead.
    func testStaleResultAfterFailedRestartDoesNotOverwriteRecoverableError() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(recognizer: recognizer, dictionary: StubDictionaryProvider())

        try await viewModel.beginUtteranceRecognition() // generation 1, succeeds
        viewModel.isSessionActive = true

        await recognizer.setShouldFailPrepare(true) // the restart's prepare() throws
        await viewModel.finishUtteranceAndRestart()

        guard case .recoverableError = viewModel.state else {
            return XCTFail("Setup failed: expected .recoverableError after the failed restart, got \(viewModel.state)")
        }

        // Generation 1's stream never closed (finish() deliberately leaves it running — see
        // MockSpeechRecognizer's doc comment) and now delivers its final result late.
        await recognizer.deliverResult(
            SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true),
            generation: 1
        )
        try await Task.sleep(for: .milliseconds(50))

        guard case .recoverableError = viewModel.state else {
            return XCTFail("A stale result from the generation abandoned by the failed restart must not overwrite .recoverableError, got \(viewModel.state)")
        }
    }

    /// PR #5 review, P1: a final result arriving from the old recognizer session while
    /// `recognizer.finish()` was still in flight used to flip `state` away from `.processing`,
    /// which made `finishUtteranceAndRestart()`'s old `state == .processing` guard fail once
    /// `finish()` resumed — permanently stopping the restart loop after one resolution.
    /// `isSessionActive` replaced that guard; this reproduces the exact race against it.
    func testLateFinalResultDuringFinishDoesNotStopRestart() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(recognizer: recognizer, dictionary: StubDictionaryProvider())

        // Prime one utterance's recognition session directly, bypassing beginListening()'s
        // permission/AVAudioSession calls — not relevant to this race.
        try await viewModel.beginUtteranceRecognition()
        viewModel.isSessionActive = true
        await recognizer.setShouldGateFinish(true)

        // Method under test. recognizer.finish() suspends because shouldGateFinish is set.
        let finishTask = Task { await viewModel.finishUtteranceAndRestart() }
        try await Task.sleep(for: .milliseconds(50))

        // While finish() is still in flight, the utterance's final result arrives on the OLD
        // stream and gets resolved. Before the fix this was exactly what broke the restart.
        await recognizer.deliverResult(SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true))
        try await Task.sleep(for: .milliseconds(50))

        guard case .resolved = viewModel.state else {
            return XCTFail("Expected the late result to resolve before finish() returns, got \(viewModel.state)")
        }

        await recognizer.releaseFinish()
        await finishTask.value

        let startCallCount = await recognizer.startCallCount
        XCTAssertEqual(
            startCallCount, 2,
            "beginUtteranceRecognition() should run once for the primed utterance and once more for the restart"
        )
    }

    /// PR #5 review, round 2, P1: `finishUtteranceAndRestart()` starts the next recognizer
    /// session right after `finish()` returns, without waiting for the *old* session's result
    /// stream to actually finish delivering. Since `AppleSpeechAnalyzerService.finish()`
    /// deliberately leaves its results task running (timing is undocumented), a stale final
    /// result from the abandoned generation could still arrive after the new generation has
    /// already started, and used to overwrite whatever the new one was doing.
    func testStaleResultFromPreviousGenerationDoesNotOverwriteNewUtterance() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(recognizer: recognizer, dictionary: StubDictionaryProvider())

        try await viewModel.beginUtteranceRecognition() // generation 1
        viewModel.isSessionActive = true
        await recognizer.setShouldGateFinish(true)

        let finishTask = Task { await viewModel.finishUtteranceAndRestart() }
        try await Task.sleep(for: .milliseconds(50))

        // Let finish() return WITHOUT a generation-1 result ever arriving. This starts
        // generation 2 — the "new utterance" that must not get stomped.
        await recognizer.releaseFinish()
        await finishTask.value
        let startCallCountAfterRestart = await recognizer.startCallCount
        XCTAssertEqual(startCallCountAfterRestart, 2)

        // The stale generation-1 final result finally shows up, now that generation 2 is live.
        await recognizer.deliverResult(
            SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true),
            generation: 1
        )
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(viewModel.state, .idle, "A stale result from an abandoned generation must not change state")
    }

    /// PR #5 review, round 2, P1: `wasListeningBeforeInterruption` used to be derived from
    /// `state`, but PR #5 intentionally leaves the session active while `.resolved`/`.ambiguous`
    /// is on screen. A phone call arriving in either of those (very common) states set the flag
    /// false, so `.endedShouldResume` never resumed listening — regressing Task 1's interruption
    /// requirement. It's now derived from `isSessionActive` instead.
    func testInterruptionDuringResolvedStateIsTreatedAsWasListening() async {
        let viewModel = ReadingSessionViewModel(recognizer: MockSpeechRecognizer(), dictionary: StubDictionaryProvider())

        _ = try? await viewModel.beginUtteranceRecognition()
        viewModel.isSessionActive = true
        await viewModel.handleRecognition(result: SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true))

        guard case .resolved = viewModel.state else {
            return XCTFail("Setup failed: expected .resolved, got \(viewModel.state)")
        }

        await viewModel.handle(interruption: .began)

        XCTAssertTrue(
            viewModel.wasListeningBeforeInterruption,
            "A session that was active while showing .resolved should still auto-resume after the interruption ends"
        )
        XCTAssertEqual(viewModel.state, .paused)
    }

    func testCameraPresentationSuspendsAndRebuildsActiveReadingPipeline() async throws {
        let recognizer = MockSpeechRecognizer()
        let speechAssets = MockSpeechAssetPreparer(isReady: true)
        let engine = ReadingSessionMockAudioEngine()
        let systemSession = ReadingSessionMockAudioSession()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            speechAssetPreparer: speechAssets,
            dictionary: StubDictionaryProvider(),
            audioCapture: AudioCaptureService(engine: engine),
            audioSession: AudioSessionController(session: systemSession)
        )
        _ = viewModel.beginSessionStartRequest()
        try await viewModel.beginUtteranceRecognition()
        viewModel.isSessionActive = true

        let shouldPresent = await viewModel.prepareForCameraPresentation()

        XCTAssertTrue(shouldPresent)
        XCTAssertFalse(viewModel.isSessionActive)
        XCTAssertEqual(viewModel.state, .paused)
        let startCallCountBeforeResume = await recognizer.startCallCount
        XCTAssertEqual(startCallCountBeforeResume, 1)
        XCTAssertEqual(systemSession.deactivateCallCount, 1)

        let context = pageContext(from: "The corridor was silent.")
        viewModel.updatePageContext(context)
        await viewModel.resumeAfterCameraPresentation()

        XCTAssertTrue(viewModel.isSessionActive)
        XCTAssertEqual(viewModel.state, .listening)
        XCTAssertEqual(viewModel.pageWords, context.uniqueWords)
        let startCallCountAfterResume = await recognizer.startCallCount
        XCTAssertEqual(startCallCountAfterResume, 2)
        XCTAssertEqual(systemSession.activateCallCount, 1)
        XCTAssertTrue(engine.isTapInstalled)

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(
                text: "corridore",
                alternatives: [],
                isFinal: true
            )
        )
        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected resumed lookup to use the camera page context")
        }
        XCTAssertEqual(entry.headword, "corridor")
    }

    func testCameraPresentationFromIdleDoesNotStartReadingSessionOnDismiss() async {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            speechAssetPreparer: MockSpeechAssetPreparer(isReady: true),
            dictionary: StubDictionaryProvider()
        )

        let shouldPresent = await viewModel.prepareForCameraPresentation()
        XCTAssertTrue(shouldPresent)
        await viewModel.resumeAfterCameraPresentation()

        XCTAssertEqual(viewModel.state, .idle)
        XCTAssertFalse(viewModel.isSessionActive)
        let startCallCount = await recognizer.startCallCount
        XCTAssertEqual(startCallCount, 0)
    }

    func testAutoAcceptResolvesAndDisplaysDictionaryEntry() async {
        let viewModel = ReadingSessionViewModel(recognizer: MockSpeechRecognizer(), dictionary: StubDictionaryProvider())

        await viewModel.handleRecognition(result: SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true))

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected .resolved, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword, "corridor")
    }

    func testFinalTranscriptHistoryKeepsNewestEntriesAtConfiguredLimit() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            configuration: ReadingSessionConfiguration(
                settledDisplayMilliseconds: 10_000,
                maximumTranscriptHistoryCount: 3
            )
        )

        for transcript in ["corridor", "melancholy", "melody", "courage"] {
            await viewModel.handleRecognition(
                result: SpeechRecognitionResult(
                    text: transcript,
                    alternatives: [],
                    isFinal: true
                )
            )
        }

        XCTAssertEqual(viewModel.finalTranscripts, ["melancholy", "melody", "courage"])
    }

    func testStopSessionPreservesBoundedTranscriptHistory() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            configuration: ReadingSessionConfiguration(
                settledDisplayMilliseconds: 10_000,
                maximumTranscriptHistoryCount: 2
            )
        )

        for transcript in ["corridor", "melancholy", "melody"] {
            await viewModel.handleRecognition(
                result: SpeechRecognitionResult(
                    text: transcript,
                    alternatives: [],
                    isFinal: true
                )
            )
        }
        await viewModel.stopSession()

        XCTAssertEqual(viewModel.finalTranscripts, ["melancholy", "melody"])
    }

    /// `ReadingSessionConfiguration.maximumTranscriptHistoryCount` is a mutable `var`, so its
    /// `>= 1` init clamp isn't guaranteed to still hold by the time it's read — the trim path
    /// must re-clamp itself rather than trap on `removeFirst` given a bypassed non-positive
    /// value (review finding on PR #27).
    func testTranscriptHistoryDoesNotTrapWhenLimitIsMutatedNonPositiveAfterInit() async {
        var configuration = ReadingSessionConfiguration(
            settledDisplayMilliseconds: 10_000,
            maximumTranscriptHistoryCount: 2
        )
        configuration.maximumTranscriptHistoryCount = -1
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            configuration: configuration
        )

        for transcript in ["corridor", "melancholy", "melody"] {
            await viewModel.handleRecognition(
                result: SpeechRecognitionResult(
                    text: transcript,
                    alternatives: [],
                    isFinal: true
                )
            )
        }

        XCTAssertEqual(viewModel.finalTranscripts, ["melody"])
    }

    func testPageContextUniqueWordsBoostCandidateResolution() async {
        let viewModel = ReadingSessionViewModel(recognizer: MockSpeechRecognizer(), dictionary: StubDictionaryProvider())
        let context = pageContext(from: "The corridor was silent.")
        viewModel.updatePageContext(context)

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "corridore", alternatives: [], isFinal: true)
        )

        XCTAssertEqual(viewModel.pageWords, context.uniqueWords)
        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected page context to resolve corridore to corridor, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword, "corridor")
    }

    func testReplacingAndClearingPageContextRemovesStaleWords() {
        let viewModel = ReadingSessionViewModel(recognizer: MockSpeechRecognizer(), dictionary: StubDictionaryProvider())

        viewModel.updatePageContext(pageContext(from: "A melancholy tune."))
        XCTAssertEqual(viewModel.pageWords, ["a", "melancholy", "tune"])

        viewModel.updatePageContext(pageContext(from: "The corridor."))
        XCTAssertEqual(viewModel.pageWords, ["the", "corridor"])

        viewModel.updatePageContext(nil)
        XCTAssertTrue(viewModel.pageWords.isEmpty)
    }

    func testAIContextUsesOnlyTheMatchingLocalSentence() throws {
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        preferences.set(true, forKey: AISettingsKeys.allowTextContextUpload)
        let service = AIRescueService(
            keyStore: APIKeyStore(secureStore: MockSecureStore()),
            aiProvider: MockAIProvider(),
            preferences: preferences
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: service
        )
        viewModel.updatePageContext(
            pageContext(from: "A melody drifted downstairs. The corridor remained silent.")
        )
        let candidate = WordCandidate(
            word: "melody",
            normalizedWord: "melody",
            source: .alternateTranscript,
            componentScores: CandidateScoreBreakdown(),
            finalScore: 0.6
        )

        let sentence = viewModel.localContextSentence(for: [candidate])

        XCTAssertEqual(sentence, "A melody drifted downstairs.")
        XCTAssertFalse(sentence?.contains("corridor") == true)
    }

    func testAIContextIsUnavailableWhenUploadIsDisabled() {
        let service = AIRescueService(
            keyStore: APIKeyStore(secureStore: MockSecureStore()),
            aiProvider: MockAIProvider()
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: service
        )
        viewModel.updatePageContext(pageContext(from: "A melody drifted downstairs."))
        let candidate = WordCandidate(
            word: "melody",
            normalizedWord: "melody",
            source: .alternateTranscript,
            componentScores: CandidateScoreBreakdown(),
            finalScore: 0.6
        )

        XCTAssertNil(viewModel.localContextSentence(for: [candidate]))
    }

    func testAmbiguousCandidatesCanBeSelected() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: AIRescueService(
                keyStore: APIKeyStore(secureStore: MockSecureStore()),
                aiProvider: MockAIProvider()
            )
        )

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )

        guard case .ambiguous(let candidates) = viewModel.state, let first = candidates.first else {
            return XCTFail("Expected .ambiguous with candidates, got \(viewModel.state)")
        }

        await viewModel.selectCandidate(first)

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected selecting a candidate to resolve, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword.lowercased(), first.normalizedWord)
    }

    func testVoiceSelectionKeepsCandidatesVisibleAndResolvesFirstCandidate() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider()
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        guard case .ambiguous(let candidates) = viewModel.state, let first = candidates.first else {
            return XCTFail("Expected .ambiguous with candidates, got \(viewModel.state)")
        }

        let detector = VoiceActivityDetector(configuration: .auto)
        for _ in 0..<4 {
            await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        }
        guard case .ambiguous(let visibleCandidates) = viewModel.state else {
            return XCTFail("Candidate display should remain visible while hearing a command")
        }
        XCTAssertEqual(visibleCandidates, candidates)

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "the first one", alternatives: [], isFinal: true)
        )

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected spoken selection to resolve, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword.lowercased(), first.normalizedWord)
    }

    func testVoiceSelectionThroughVADFinishKeepsResolvedDisplay() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            dictionary: StubDictionaryProvider()
        )
        try await viewModel.beginUtteranceRecognition()
        viewModel.isSessionActive = true
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        guard case .ambiguous(let candidates) = viewModel.state, let first = candidates.first else {
            return XCTFail("Expected candidates before the spoken selection")
        }

        let detector = VoiceActivityDetector(configuration: commandVADConfiguration())
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        await recognizer.setShouldGateFinish(true)
        let speechEnd = Task {
            await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        }
        try await Task.sleep(for: .milliseconds(20))

        await recognizer.deliverResult(
            SpeechRecognitionResult(text: "first", alternatives: [], isFinal: true),
            generation: 1
        )
        try await Task.sleep(for: .milliseconds(20))
        await recognizer.releaseFinish()
        await speechEnd.value

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Spoken selection should remain resolved after recognition restarts")
        }
        XCTAssertEqual(entry.headword.lowercased(), first.normalizedWord)
        let startCallCount = await recognizer.startCallCount
        XCTAssertEqual(startCallCount, 2)
        await viewModel.stopSession()
    }

    func testUnmatchedVoiceSelectionStartsFreshLookupInsteadOfRearmingSettlePeriod() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider()
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        guard case .ambiguous = viewModel.state else {
            return XCTFail("Expected initial lookup to be ambiguous, got \(viewModel.state)")
        }

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true)
        )

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected unmatched speech to start a fresh lookup, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword, "corridor")
    }

    func testSpeechOnsetKeepsResolvedDisplayUntilValidUtteranceEnds() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider()
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true)
        )

        let detector = VoiceActivityDetector(configuration: .auto)
        for _ in 0..<4 {
            await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        }

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Definition should remain visible until VAD confirms a full utterance")
        }
        XCTAssertEqual(entry.headword, "corridor")
    }

    func testSubMinimumNoiseBurstDoesNotClearResolvedDisplay() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            dictionary: StubDictionaryProvider()
        )
        try await viewModel.beginUtteranceRecognition()
        viewModel.isSessionActive = true
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true)
        )

        let detector = VoiceActivityDetector(configuration: noiseBurstVADConfiguration())
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("A discarded noise burst should not clear the resolved definition")
        }
        XCTAssertEqual(entry.headword, "corridor")
        let startCallCount = await recognizer.startCallCount
        XCTAssertEqual(startCallCount, 2)
        await viewModel.stopSession()
    }

    func testFreshLookupThroughVADReplacesResolvedDisplay() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            dictionary: StubDictionaryProvider()
        )
        try await viewModel.beginUtteranceRecognition()
        viewModel.isSessionActive = true
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true)
        )

        let detector = VoiceActivityDetector(configuration: commandVADConfiguration())
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        await recognizer.setShouldGateFinish(true)
        let speechEnd = Task {
            await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        }
        try await Task.sleep(for: .milliseconds(20))

        await recognizer.deliverResult(
            SpeechRecognitionResult(text: "melody", alternatives: [], isFinal: true),
            generation: 1
        )
        try await Task.sleep(for: .milliseconds(20))
        await recognizer.releaseFinish()
        await speechEnd.value

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("A recognized word should replace the previous definition")
        }
        XCTAssertEqual(entry.headword, "melody")
        let startCallCount = await recognizer.startCallCount
        XCTAssertEqual(startCallCount, 2)
        await viewModel.stopSession()
    }

    func testLookupAcceptsFinalResultThatArrivesAfterFinishReturns() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            speechAssetPreparer: MockSpeechAssetPreparer(isReady: true),
            dictionary: StubDictionaryProvider(),
            audioCapture: AudioCaptureService(engine: ReadingSessionMockAudioEngine()),
            audioSession: AudioSessionController(session: ReadingSessionMockAudioSession()),
            permissionRequester: SystemVoicePermissionRequester(
                requestMicrophone: { $0(true) },
                requestSpeech: { $0(.authorized) }
            )
        )
        await viewModel.startSession()
        let detector = VoiceActivityDetector(configuration: commandVADConfiguration())
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        let speechEnd = Task {
            await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        }
        try await Task.sleep(for: .milliseconds(30))

        XCTAssertEqual(viewModel.state, .processing)
        let startCountBeforeFinal = await recognizer.startCallCount
        XCTAssertEqual(startCountBeforeFinal, 1)
        await recognizer.deliverResult(
            SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true),
            generation: 1
        )
        await speechEnd.value
        let startCountAfterFinal = await recognizer.startCallCount
        XCTAssertEqual(startCountAfterFinal, 2)
        XCTAssertEqual(viewModel.finalTranscripts, ["corridor"])
        await viewModel.stopSession()
    }

    func testLookupWithoutFinalResultReturnsToListeningAndAcceptsNextUtterance() async {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            speechAssetPreparer: MockSpeechAssetPreparer(isReady: true),
            dictionary: StubDictionaryProvider(),
            configuration: ReadingSessionConfiguration(
                settledDisplayMilliseconds: 30_000,
                ordinaryFinalResultGraceMilliseconds: 20
            ),
            audioCapture: AudioCaptureService(engine: ReadingSessionMockAudioEngine()),
            audioSession: AudioSessionController(session: ReadingSessionMockAudioSession()),
            permissionRequester: SystemVoicePermissionRequester(
                requestMicrophone: { $0(true) },
                requestSpeech: { $0(.authorized) }
            )
        )
        await viewModel.startSession()
        let detector = VoiceActivityDetector(configuration: commandVADConfiguration())
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "corr", alternatives: [], isFinal: false)
        )
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)

        XCTAssertEqual(viewModel.state, .listening)
        XCTAssertTrue(viewModel.partialTranscript.isEmpty)
        XCTAssertTrue(viewModel.finalTranscripts.isEmpty)
        let startCount = await recognizer.startCallCount
        XCTAssertEqual(startCount, 2)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        XCTAssertEqual(viewModel.state, .hearing)
        await viewModel.stopSession()
    }

    func testEnglishExitCommandLeavesAmbiguousDisplayImmediately() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider()
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "never mind", alternatives: [], isFinal: true)
        )

        XCTAssertEqual(viewModel.state, .listening)
    }

    func testResolvedDisplayAcceptsFreshLookupImmediately() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider()
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true)
        )

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "melody", alternatives: [], isFinal: true)
        )

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected a fresh lookup to replace the resolved display")
        }
        XCTAssertEqual(entry.headword, "melody")
    }

    func testResolvedDisplayStillAcceptsExitCommandWithoutSettleProtection() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider()
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "corridor", alternatives: [], isFinal: true)
        )

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "下一个", alternatives: [], isFinal: true)
        )

        XCTAssertEqual(viewModel.state, .listening)
    }

    func testAmbiguousDisplayTimesOutToFreeListening() async throws {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            configuration: ReadingSessionConfiguration(settledDisplayMilliseconds: 20)
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        guard case .ambiguous = viewModel.state else {
            return XCTFail("Expected candidates before the settle timeout")
        }

        try await Task.sleep(for: .milliseconds(60))

        XCTAssertEqual(viewModel.state, .listening)
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "melody", alternatives: [], isFinal: true)
        )
        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("A lookup after settle timeout should resolve normally")
        }
        XCTAssertEqual(entry.headword, "melody")
    }

    func testSpeakingPausesAmbiguousDisplayTimeout() async throws {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            configuration: ReadingSessionConfiguration(settledDisplayMilliseconds: 20)
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )

        let detector = VoiceActivityDetector(configuration: .auto)
        for _ in 0..<4 {
            await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        }
        try await Task.sleep(for: .milliseconds(60))

        guard case .ambiguous = viewModel.state else {
            return XCTFail("An in-progress selection command must pause the settle timeout")
        }
        await viewModel.stopSession()
    }

    func testCandidateTimeoutStaysPausedUntilFinalTranscriptArrives() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            dictionary: StubDictionaryProvider(),
            configuration: ReadingSessionConfiguration(
                settledDisplayMilliseconds: 20,
                finalTranscriptFallbackMilliseconds: 200
            )
        )
        try await viewModel.beginUtteranceRecognition()
        viewModel.isSessionActive = true
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        guard case .ambiguous(let candidates) = viewModel.state, let first = candidates.first else {
            return XCTFail("Expected candidates before the spoken selection")
        }

        let detector = VoiceActivityDetector(configuration: commandVADConfiguration())
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)

        try await Task.sleep(for: .milliseconds(60))
        guard case .ambiguous = viewModel.state else {
            return XCTFail("Recognition latency must not consume the candidate timeout")
        }

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "first", alternatives: [], isFinal: true)
        )
        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("The delayed final transcript should still select a candidate")
        }
        XCTAssertEqual(entry.headword.lowercased(), first.normalizedWord)
        await viewModel.stopSession()
    }

    func testCandidateTimeoutFallsBackWhenFinalTranscriptNeverArrives() async throws {
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            dictionary: StubDictionaryProvider(),
            configuration: ReadingSessionConfiguration(
                settledDisplayMilliseconds: 20,
                finalTranscriptFallbackMilliseconds: 20
            )
        )
        try await viewModel.beginUtteranceRecognition()
        viewModel.isSessionActive = true
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        guard case .ambiguous = viewModel.state else {
            return XCTFail("Expected candidates before the spoken selection")
        }

        let detector = VoiceActivityDetector(configuration: commandVADConfiguration())
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)

        try await Task.sleep(for: .milliseconds(60))
        XCTAssertEqual(viewModel.state, .listening)
        await viewModel.stopSession()
    }

    func testStopSessionCancelsAmbiguousDisplayTimeout() async throws {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            configuration: ReadingSessionConfiguration(settledDisplayMilliseconds: 20)
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )

        await viewModel.stopSession()
        try await Task.sleep(for: .milliseconds(60))

        XCTAssertEqual(viewModel.state, .idle)
    }

    func testOutOfRangeVoiceSelectionKeepsCandidatesVisible() async {
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider()
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        guard case .ambiguous(let originalCandidates) = viewModel.state else {
            return XCTFail("Expected initial lookup to be ambiguous, got \(viewModel.state)")
        }

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "choose the tenth one", alternatives: [], isFinal: true)
        )

        guard case .ambiguous(let remainingCandidates) = viewModel.state else {
            return XCTFail("Expected out-of-range selection to preserve candidates, got \(viewModel.state)")
        }
        XCTAssertEqual(remainingCandidates, originalCandidates)
    }

    func testVoiceSelectionIsNotOverwrittenByAnEarlierAIRequest() async throws {
        let provider = MockAIProvider()
        await provider.setWordDelay(.milliseconds(100))
        let keyStore = APIKeyStore(secureStore: MockSecureStore())
        try keyStore.save("test-key", for: .openAI)
        let service = AIRescueService(
            keyStore: keyStore,
            aiProvider: provider
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: service
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        guard case .ambiguous(let candidates) = viewModel.state, candidates.count >= 2 else {
            return XCTFail("Expected at least two candidates, got \(viewModel.state)")
        }
        let selectedByVoice = candidates[0]
        let selectedByAI = candidates[1]
        await provider.setWordResult(
            .success(
                try AIWordResolutionResponse(
                    selectedWord: selectedByAI.normalizedWord,
                    confidence: 0.9,
                    reasonCode: "candidate_match"
                )
            )
        )

        let aiRequest = Task { await viewModel.askAI() }
        var aiCallCount = await provider.wordCallCount
        for _ in 0..<100 where aiCallCount == 0 {
            await Task.yield()
            aiCallCount = await provider.wordCallCount
        }
        XCTAssertEqual(aiCallCount, 1, "The stale AI request must be in flight before voice selection")
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "the first one", alternatives: [], isFinal: true)
        )
        await aiRequest.value

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected spoken selection to remain resolved, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword.lowercased(), selectedByVoice.normalizedWord)
    }

    func testAmbiguousCandidatesCanUseManualAIRescue() async throws {
        let provider = MockAIProvider()
        await provider.setWordResult(
            .success(
                try AIWordResolutionResponse(
                    selectedWord: "melody",
                    confidence: 0.91,
                    reasonCode: "candidate_match"
                )
            )
        )
        let secureStore = MockSecureStore()
        let keyStore = APIKeyStore(secureStore: secureStore)
        try keyStore.save("test-key", for: .openAI)
        let preferences = try XCTUnwrap(UserDefaults(suiteName: #function))
        preferences.removePersistentDomain(forName: #function)
        let service = AIRescueService(
            keyStore: keyStore,
            aiProvider: provider,
            preferences: preferences
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: service
        )

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        XCTAssertTrue(viewModel.canAskAI)

        await viewModel.askAI()

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected AI-selected candidate to resolve, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword, "melody")
    }

    func testAIRequestPausesAmbiguousDisplayTimeoutUntilResponse() async throws {
        let provider = MockAIProvider()
        await provider.setWordDelay(.milliseconds(150))
        await provider.setWordResult(
            .success(
                try AIWordResolutionResponse(
                    selectedWord: "melody",
                    confidence: 0.91,
                    reasonCode: "candidate_match"
                )
            )
        )
        let keyStore = APIKeyStore(secureStore: MockSecureStore())
        try keyStore.save("test-key", for: .openAI)
        let service = AIRescueService(
            keyStore: keyStore,
            aiProvider: provider
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: service,
            configuration: ReadingSessionConfiguration(settledDisplayMilliseconds: 20)
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )

        let aiRequest = Task { await viewModel.askAI() }
        var aiCallCount = await provider.wordCallCount
        for _ in 0..<100 where aiCallCount == 0 {
            await Task.yield()
            aiCallCount = await provider.wordCallCount
        }
        XCTAssertEqual(aiCallCount, 1)

        // Candidate-selection audio normally rearms the settle timer when VAD ends.
        // While AI is still running, that path must leave the timer paused too.
        let detector = VoiceActivityDetector(configuration: commandVADConfiguration())
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: true), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        await viewModel.handleCaptured(buffer: makeAudioBuffer(voiced: false), detector: detector)
        try await Task.sleep(for: .milliseconds(50))

        guard case .ambiguous = viewModel.state else {
            return XCTFail("The candidate display must outlive its timer while AI is in flight")
        }
        XCTAssertTrue(viewModel.isAIRequestInFlight)

        await aiRequest.value
        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected the in-flight AI response to resolve, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword, "melody")
    }

    func testFailedAIRequestRestartsDisplayTimeoutAfterShowingError() async throws {
        let provider = MockAIProvider()
        await provider.setWordDelay(.milliseconds(80))
        await provider.setWordResult(.failure(.networkUnavailable))
        let keyStore = APIKeyStore(secureStore: MockSecureStore())
        try keyStore.save("test-key", for: .openAI)
        let service = AIRescueService(
            keyStore: keyStore,
            aiProvider: provider
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: service,
            configuration: ReadingSessionConfiguration(settledDisplayMilliseconds: 40)
        )
        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )

        let aiRequest = Task { await viewModel.askAI() }
        try await Task.sleep(for: .milliseconds(60))
        guard case .ambiguous = viewModel.state else {
            return XCTFail("A slow failed request must not lose its candidates before failing")
        }

        await aiRequest.value
        guard case .ambiguous = viewModel.state else {
            return XCTFail("A failed AI request must keep the local candidates visible")
        }
        XCTAssertFalse(viewModel.isAIRequestInFlight)
        XCTAssertNotNil(viewModel.aiStatusError)

        try await Task.sleep(for: .milliseconds(70))
        XCTAssertEqual(viewModel.state, .listening)
    }

    func testAINetworkFailureKeepsLocalCandidates() async throws {
        let provider = MockAIProvider()
        await provider.setWordResult(.failure(.networkUnavailable))
        let keyStore = APIKeyStore(secureStore: MockSecureStore())
        try keyStore.save("test-key", for: .openAI)
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        let service = AIRescueService(
            keyStore: keyStore,
            aiProvider: provider,
            preferences: preferences
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: service
        )

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )
        await viewModel.askAI()

        guard case .ambiguous(let candidates) = viewModel.state else {
            return XCTFail("Expected local candidates to remain, got \(viewModel.state)")
        }
        XCTAssertFalse(candidates.isEmpty)
        let message = viewModel.aiStatusError?.message(locale: Locale(identifier: "en"))
        XCTAssertTrue(message?.contains("Local lookup still works") == true)
    }

    func testAutomaticAIRescueRunsOnlyWhenEnabled() async throws {
        let provider = MockAIProvider()
        await provider.setWordResult(
            .success(
                try AIWordResolutionResponse(
                    selectedWord: "melody",
                    confidence: 0.9,
                    reasonCode: "candidate_match"
                )
            )
        )
        let keyStore = APIKeyStore(secureStore: MockSecureStore())
        try keyStore.save("test-key", for: .openAI)
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        preferences.set(true, forKey: AISettingsKeys.automaticRescueEnabled)
        let service = AIRescueService(
            keyStore: keyStore,
            aiProvider: provider,
            preferences: preferences
        )
        let viewModel = ReadingSessionViewModel(
            recognizer: MockSpeechRecognizer(),
            dictionary: StubDictionaryProvider(),
            aiRescueService: service
        )

        await viewModel.handleRecognition(
            result: SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true)
        )

        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail("Expected automatic AI rescue to resolve, got \(viewModel.state)")
        }
        XCTAssertEqual(entry.headword, "melody")
    }

    /// Task 38 regression. Automatic rescue runs inside `recognitionTask`; the next utterance's
    /// `beginUtteranceRecognition()` cancels that task. Before the fix, that cancellation
    /// reached the in-flight provider call (on device: NSURLErrorDomain -999) and the candidate
    /// display showed a provider error instead of the AI's answer.
    func testAutomaticAIRescueSurvivesTheNextUtteranceRestart() async throws {
        let provider = MockAIProvider()
        await provider.setWordDelay(.milliseconds(150))
        await provider.setWordResult(
            .success(
                try AIWordResolutionResponse(
                    selectedWord: "melody",
                    confidence: 0.9,
                    reasonCode: "candidate_match"
                )
            )
        )
        let keyStore = APIKeyStore(secureStore: MockSecureStore())
        try keyStore.save("test-key", for: .openAI)
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        preferences.set(true, forKey: AISettingsKeys.automaticRescueEnabled)
        let recognizer = MockSpeechRecognizer()
        let viewModel = ReadingSessionViewModel(
            recognizer: recognizer,
            dictionary: StubDictionaryProvider(),
            aiRescueService: AIRescueService(
                keyStore: keyStore,
                aiProvider: provider,
                preferences: preferences
            )
        )

        try await viewModel.beginUtteranceRecognition()
        await recognizer.deliverResult(
            SpeechRecognitionResult(text: "mel", alternatives: ["melody"], isFinal: true),
            generation: 1
        )
        var aiCallCount = await provider.wordCallCount
        for _ in 0..<200 where aiCallCount == 0 {
            try await Task.sleep(for: .milliseconds(5))
            aiCallCount = await provider.wordCallCount
        }
        XCTAssertEqual(aiCallCount, 1)

        // The mic keeps listening while candidates are shown: the next utterance restarts.
        try await viewModel.beginUtteranceRecognition()

        for _ in 0..<200 {
            if case .resolved = viewModel.state { break }
            try await Task.sleep(for: .milliseconds(5))
        }
        guard case .resolved(let entry) = viewModel.state else {
            return XCTFail(
                "Automatic AI rescue must survive an utterance restart; state \(viewModel.state), error \(String(describing: viewModel.aiStatusError))"
            )
        }
        XCTAssertEqual(entry.headword, "melody")
        XCTAssertNil(viewModel.aiStatusError)
    }

    func testSelectCandidateWithMissingDictionaryEntryFallsBackToListening() async {
        let viewModel = ReadingSessionViewModel(recognizer: MockSpeechRecognizer(), dictionary: FailingDictionaryProvider())
        let candidate = WordCandidate(
            word: "ghost",
            normalizedWord: "ghost",
            source: .exactTranscript,
            componentScores: CandidateScoreBreakdown(),
            finalScore: 0.9
        )

        await viewModel.selectCandidate(candidate)

        XCTAssertEqual(viewModel.state, .listening)
    }

    private func pageContext(from text: String) -> PageContext {
        OCRTextNormalizer().pageContext(from: [
            OCRLine(
                text: text,
                confidence: 0.95,
                boundingBox: OCRBoundingBox(x: 0, y: 0, width: 1, height: 1)
            )
        ])
    }

    private func commandVADConfiguration() -> VoiceActivityConfiguration {
        VoiceActivityConfiguration(
            preRollMilliseconds: 100,
            speechStartMilliseconds: 50,
            endSilenceMilliseconds: 100,
            minimumUtteranceMilliseconds: 50,
            maximumUtteranceMilliseconds: 1_000,
            speechOnsetEnergyThreshold: 0.005,
            endSpeechEnergyDropRatio: 0.35,
            endSpeechEnergyFloor: 0.005,
            endSpeechResumeMilliseconds: 100,
            ambientEnergySmoothingFactor: 0.1,
            speechEnergySmoothingFactor: 0.2
        )
    }

    private func noiseBurstVADConfiguration() -> VoiceActivityConfiguration {
        VoiceActivityConfiguration(
            preRollMilliseconds: 100,
            speechStartMilliseconds: 50,
            endSilenceMilliseconds: 100,
            minimumUtteranceMilliseconds: 250,
            maximumUtteranceMilliseconds: 1_000,
            speechOnsetEnergyThreshold: 0.005,
            endSpeechEnergyDropRatio: 0.15,
            endSpeechEnergyFloor: 0.005,
            endSpeechResumeMilliseconds: 100,
            ambientEnergySmoothingFactor: 0.1,
            speechEnergySmoothingFactor: 0.2
        )
    }
}

private actor FailingDictionaryProvider: DictionaryProviding {
    private let error: DictionaryDatabaseError?

    init(error: DictionaryDatabaseError? = nil) {
        self.error = error
    }

    func contains(_ word: String) async -> Bool { false }
    func lookup(_ word: String) async throws -> DictionaryEntry? {
        if let error { throw error }
        return nil
    }
    func search(prefix: String, limit: Int) async -> [DictionaryEntry] { [] }
}

private nonisolated final class ReadingSessionMockAudioEngine: AudioEngineControlling, @unchecked Sendable {
    private let lock = NSLock()
    private var _isTapInstalled = false

    var isTapInstalled: Bool {
        lock.withLock { _isTapInstalled }
    }

    nonisolated func inputFormat() -> AVAudioFormat {
        AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
    }

    nonisolated func installTap(
        bufferSize: AVAudioFrameCount,
        format: AVAudioFormat?,
        block: @escaping AVAudioNodeTapBlock
    ) {
        lock.withLock { _isTapInstalled = true }
    }

    nonisolated func removeTap() {
        lock.withLock { _isTapInstalled = false }
    }

    nonisolated func prepare() {}
    nonisolated func start() throws {}
    nonisolated func stop() {}
}

private nonisolated final class ReadingSessionMockAudioSession: AudioSessionControlling, @unchecked Sendable {
    private let lock = NSLock()
    private var _activateCallCount = 0
    private var _deactivateCallCount = 0

    var activateCallCount: Int {
        lock.withLock { _activateCallCount }
    }

    var deactivateCallCount: Int {
        lock.withLock { _deactivateCallCount }
    }

    nonisolated func activateForVoiceCapture() {
        lock.withLock { _activateCallCount += 1 }
    }

    nonisolated func deactivateVoiceCapture() {
        lock.withLock { _deactivateCallCount += 1 }
    }
}
