@preconcurrency import AVFAudio
import Foundation
import Observation
import os
import VoiceLexCore

@MainActor
@Observable
final class ReadingSessionViewModel {
    private(set) var state: ReadingSessionState = .idle {
        didSet { updateDisplaySettlePeriod(for: state) }
    }
    private(set) var partialTranscript: String = ""
    /// Process-lifetime transcript history shown by `ReadingSessionView`. It survives
    /// Pause/Start cycles but is bounded by `ReadingSessionConfiguration`.
    private(set) var finalTranscripts: [String] = []
    private(set) var lastUtteranceLatencyMilliseconds: Double?

    private let recognizer: any SpeechRecognizing
    private let permissionRequester: any VoicePermissionRequesting
    private let speechAssetPreparer: any SpeechAssetPreparing
    private let audioCapture: AudioCaptureService
    private let audioSession: AudioSessionController
    private let interruptionHandler = AudioInterruptionHandler()
    private var vad: VoiceActivityDetector?

    private let commandParser = CommandParser()
    private let candidateSelectionParser = CandidateSelectionParser()
    private let sessionExitCommandParser = SessionExitCommandParser()
    private let configuration: ReadingSessionConfiguration
    private let dictionary: any DictionaryProviding
    private let candidateResolver: CandidateResolver
    private var pageContext: PageContext?
    private(set) var pageWords: [String] = []
    private let aiRescueService: AIRescueService
    private var pendingAIRequest: AIWordResolutionRequest?
    private var aiRequestGeneration = 0
    /// Persists visible candidates while the settle period recognizes a spoken command
    /// without replacing the candidate display with transient hearing/processing states.
    private var voiceSelectableCandidates: [WordCandidate]?
    private(set) var canAskAI = false
    private(set) var isAIRequestInFlight = false
    private(set) var aiStatusError: UserFacingError?
    /// Small rolling history fed into candidate scoring as `recentWords` (PRD §6.6.2's
    /// "最近用户纠正过的词可以获得轻微加权"). Capped so it never dominates the score.
    private var recentResolvedWords: [String] = []

    private var recognitionTask: Task<Void, Never>?
    private enum FinalResultState {
        case awaiting, received, streamEnded
    }
    private var finalResultState = FinalResultState.awaiting
    private var finalResultSignal: AsyncStream<Void>.Continuation?
    private var finalizingUtteranceGeneration: Int?
    private var interruptionTask: Task<Void, Never>?
    private var displaySettleTask: Task<Void, Never>?
    private var isDisplaySettleActive = false
    private var isResolvedDisplayFollowUp = false
    private var utteranceStartedAt: Date?
    /// Internal (not private) so tests can assert on it directly after calling `handle(interruption:)`.
    var wasListeningBeforeInterruption = false
    /// A generation token keeps a cancelled async startup from resuming after a newer Start.
    private var nextSessionStartGeneration = 0
    private var activeSessionStartGeneration: Int?
    /// Bumped every time `beginUtteranceRecognition()` starts a fresh recognizer session. Each
    /// consumer task captures its own generation and discards results once a newer generation
    /// has started — otherwise a result from an abandoned session that arrives late (Speech's
    /// finish()/results timing isn't documented — see AppleSpeechAnalyzerService.finish()) can
    /// overwrite state a newer, still-live utterance already moved past (PR #5 review, round 2).
    private var currentUtteranceGeneration = 0
    /// Gates whether captured buffers get forwarded to the recognizer. False during the brief
    /// window between one utterance's `finish()` and the next utterance's `start()`.
    private var isAcceptingAudio = false
    /// True between VAD `.speechStarted` and `.speechEnded`/`.speechDiscarded`/`.maxDurationReached`.
    /// While false, captured audio goes into `preRoll` instead of the recognizer, so idle
    /// silence is never streamed to SpeechAnalyzer (PRD §6.3; PR #2 retrospective review, P2).
    private var isUserSpeaking = false
    private var preRoll = PreRollAudioBuffer(maximumMilliseconds: VoiceActivityConfiguration.auto.preRollMilliseconds)
    private var utteranceRestartCount = 0
    private var isCameraPresentationActive = false
    private var shouldResumeAfterCameraPresentation = false
    private static let recognitionLocale = Locale(identifier: "en-US")
    /// True for the lifetime of a listening session (between a successful `beginListening()`
    /// and `stopSession()`/an interruption). This — not `state` — is what
    /// `finishUtteranceAndRestart()` checks before restarting recognition. `state` can move to
    /// `.resolved`/`.ambiguous` while `recognizer.finish()` is still in flight (PR #5 review,
    /// P1: a late result arriving mid-`finish()` used to make the `state == .processing` guard
    /// fail, permanently stopping the restart loop after the first successful resolution).
    /// Internal (not private) so tests can drive it directly, bypassing the permission
    /// / AVAudioSession flow in beginListening().
    var isSessionActive = false

    init(
        recognizer: (any SpeechRecognizing)? = nil,
        speechAssetPreparer: (any SpeechAssetPreparing)? = nil,
        dictionary: (any DictionaryProviding)? = nil,
        aiRescueService: AIRescueService? = nil,
        configuration: ReadingSessionConfiguration = .default,
        audioCapture: AudioCaptureService? = nil,
        audioSession: AudioSessionController? = nil,
        permissionRequester: any VoicePermissionRequesting = SystemVoicePermissionRequester()
    ) {
        self.recognizer = recognizer ?? AppleSpeechAnalyzerService()
        self.permissionRequester = permissionRequester
        self.speechAssetPreparer = speechAssetPreparer ?? SpeechAssetInventoryManager.shared
        self.audioCapture = audioCapture ?? AudioCaptureService()
        self.audioSession = audioSession ?? AudioSessionController()
        let resolvedDictionary = dictionary ?? SQLiteDictionaryProvider.bundled()
        self.dictionary = resolvedDictionary
        self.candidateResolver = CandidateResolver(dictionary: resolvedDictionary)
        self.aiRescueService = aiRescueService ?? AIRescueService()
        self.configuration = configuration
        // Subscribed exactly once for the ViewModel's lifetime (not per startSession() call) —
        // re-subscribing on every retry from a recoverable/paused state would stack duplicate
        // NotificationCenter observers and fire `handle(interruption:)` multiple times per event.
        observeInterruptions()
    }

    func startSession() async {
        guard state == .idle || isRecoverable(state) else { return }
        let generation = beginSessionStartRequest()
        state = .requestingPermission

        do {
            _ = try await dictionary.lookup("")
        } catch {
            guard isCurrentSessionStart(generation) else { return }
            activeSessionStartGeneration = nil
            state = .recoverableError(dictionaryAppError(for: error))
            return
        }

        do {
            try await permissionRequester.requestPermissions()
        } catch {
            guard isCurrentSessionStart(generation) else { return }
            activeSessionStartGeneration = nil
            state = .recoverableError(error)
            return
        }

        guard isCurrentSessionStart(generation) else { return }
        await beginListening(for: generation)
    }

    func stopSession() async {
        cancelDisplaySettlePeriod()
        cancelUtteranceFinalization()
        isCameraPresentationActive = false
        shouldResumeAfterCameraPresentation = false
        activeSessionStartGeneration = nil
        isSessionActive = false
        recognitionTask?.cancel()
        recognitionTask = nil
        isAcceptingAudio = false
        isUserSpeaking = false
        isResolvedDisplayFollowUp = false
        preRoll.removeAll()
        utteranceRestartCount = 0
        await audioCapture.stop()
        await recognizer.cancel()
        await audioSession.deactivate()
        vad = nil
        recentResolvedWords = []
        clearPendingAIRescue()
        state = .idle
        partialTranscript = ""
    }

    /// Called by the view when the user taps one of the `.ambiguous` candidates.
    func selectCandidate(_ candidate: WordCandidate) async {
        clearPendingAIRescue()
        await accept(candidate)
    }

    func updatePageContext(_ pageContext: PageContext?) {
        self.pageContext = pageContext
        pageWords = pageContext?.uniqueWords ?? []
        AppLogger.session.info(
            "Page context updated; available: \(pageContext != nil, privacy: .public); unique word count: \(self.pageWords.count, privacy: .public)"
        )
    }

    var canPresentCamera: Bool {
        switch state {
        case .requestingPermission, .preparingSpeechRecognition:
            false
        default:
            true
        }
    }

    /// The camera owns the device capture hardware while it is presented. Stop the reading
    /// pipeline explicitly instead of relying on AVAudioSession interruption notifications,
    /// which are not guaranteed to include a resumable `.ended` event for camera capture.
    func prepareForCameraPresentation() async -> Bool {
        guard canPresentCamera, !isCameraPresentationActive else { return false }

        isCameraPresentationActive = true
        shouldResumeAfterCameraPresentation = isSessionActive
        AppLogger.session.info(
            "Preparing camera presentation; reading session will resume: \(self.shouldResumeAfterCameraPresentation, privacy: .public)"
        )

        guard shouldResumeAfterCameraPresentation else { return true }
        await suspendActiveSession(
            stateAfterSuspension: .paused,
            deactivatesAudioSession: true
        )
        return true
    }

    func resumeAfterCameraPresentation() async {
        guard isCameraPresentationActive else { return }
        let shouldResume = shouldResumeAfterCameraPresentation
        shouldResumeAfterCameraPresentation = false

        guard shouldResume, let generation = activeSessionStartGeneration else {
            isCameraPresentationActive = false
            AppLogger.session.info("Camera dismissed; no active reading session to resume")
            return
        }

        AppLogger.session.info("Camera dismissed; rebuilding reading audio pipeline")
        await beginListening(for: generation)
        isCameraPresentationActive = false
        AppLogger.session.info(
            "Camera recovery completed; reading session active: \(self.isSessionActive, privacy: .public)"
        )
    }

    func askAI() async {
        guard let pendingAIRequest, canAskAI, !isAIRequestInFlight else { return }
        let requestGeneration = aiRequestGeneration
        pauseDisplaySettleTimer()
        isAIRequestInFlight = true
        aiStatusError = nil
        AppLogger.ai.info("AI rescue request started; display settle timer paused")
        defer {
            if isCurrentAIRequest(pendingAIRequest, generation: requestGeneration) {
                isAIRequestInFlight = false
                if isProtectedCandidateDisplay(state), isDisplaySettleActive {
                    scheduleDisplaySettlePeriod()
                }
            }
        }

        do {
            // Automatic rescue runs inline on `recognitionTask`, and every utterance restart
            // (`beginUtteranceRecognition()`) cancels that task to retire its result consumer.
            // The mic keeps listening while candidates are shown, so the very next utterance
            // used to cancel this request mid-flight (NSURLErrorDomain -999, seen on device in
            // July and December 2026). An unstructured Task does not inherit the caller's
            // cancellation; staleness is still decided by the generation checks below.
            let service = aiRescueService
            let request = pendingAIRequest
            let response = try await Task { try await service.resolveWord(request) }.value
            guard isCurrentAIRequest(pendingAIRequest, generation: requestGeneration) else {
                AppLogger.ai.info(
                    "Discarding AI rescue response because its candidate request is no longer current"
                )
                return
            }
            guard isProtectedCandidateDisplay(state) else {
                AppLogger.ai.info(
                    "Discarding AI rescue response because the candidate display is no longer active"
                )
                clearPendingAIRescue()
                return
            }
            guard let candidate = pendingAIRequest.candidates.first(where: {
                $0.word.caseInsensitiveCompare(response.selectedWord) == .orderedSame
            }) else {
                throw AIServiceError.malformedResponse
            }
            let resolvedCandidate = WordCandidate(
                word: candidate.word,
                normalizedWord: candidate.word.lowercased(),
                source: .ai,
                componentScores: CandidateScoreBreakdown(),
                finalScore: response.confidence
            )
            clearPendingAIRescue()
            await accept(resolvedCandidate)
        } catch {
            guard isCurrentAIRequest(pendingAIRequest, generation: requestGeneration) else {
                AppLogger.ai.info(
                    "Discarding AI rescue failure because its candidate request is no longer current"
                )
                return
            }
            guard isProtectedCandidateDisplay(state) else {
                AppLogger.ai.info(
                    "Discarding AI rescue failure because the candidate display is no longer active"
                )
                clearPendingAIRescue()
                return
            }
            if error is CancellationError {
                // A cancelled request is not a provider verdict; keep the candidates and let
                // the user retry instead of claiming the provider rejected it.
                AppLogger.ai.info("AI rescue request was cancelled before a response arrived")
                return
            }
            AppLogger.ai.error(
                "AI rescue request failed: \(String(describing: error), privacy: .public)"
            )
            aiStatusError = .from(error, fallback: .aiRescueFailed)
        }
    }

    private func isCurrentAIRequest(
        _ request: AIWordResolutionRequest,
        generation: Int
    ) -> Bool {
        aiRequestGeneration == generation && pendingAIRequest == request
    }

    private func isRecoverable(_ state: ReadingSessionState) -> Bool {
        switch state {
        case .recoverableError, .paused: return true
        default: return false
        }
    }

    /// Internal so cancellation tests can drive the same generation semantics as Start
    /// without invoking system permission prompts.
    @discardableResult
    func beginSessionStartRequest() -> Int {
        nextSessionStartGeneration += 1
        activeSessionStartGeneration = nextSessionStartGeneration
        return nextSessionStartGeneration
    }

    private func isCurrentSessionStart(_ generation: Int) -> Bool {
        activeSessionStartGeneration == generation
    }

    private func beginListening(for generation: Int) async {
        guard isCurrentSessionStart(generation) else { return }

        do {
            guard try await prepareSpeechRecognitionIfNeeded(for: generation) else { return }
            try await audioSession.activate()
            guard isCurrentSessionStart(generation) else {
                await audioSession.deactivate()
                return
            }

            let detector = VoiceActivityDetector(configuration: .auto)
            vad = detector
            utteranceRestartCount = 0

            // Also gives us the recognizer's preferred audio format, needed once to configure
            // the capture converter — subsequent per-utterance restarts reuse the same tap.
            let format = try await beginUtteranceRecognition()
            guard isCurrentSessionStart(generation) else {
                await recognizer.cancel()
                await audioSession.deactivate()
                return
            }

            let resolvedFormat = format ?? AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
            try await audioCapture.start(targetFormat: resolvedFormat) { [weak self] buffer in
                guard let self else { return }
                Task { await self.handleCaptured(buffer: buffer, detector: detector) }
            }
            guard isCurrentSessionStart(generation) else {
                await audioCapture.stop()
                await recognizer.cancel()
                await audioSession.deactivate()
                return
            }

            isSessionActive = true
            state = .listening
        } catch let error as AppError {
            guard isCurrentSessionStart(generation) else { return }
            await enterRecoverableError(error)
        } catch {
            guard isCurrentSessionStart(generation) else { return }
            await enterRecoverableError(.audioEngineFailure(String(describing: error)))
        }
    }

    /// Internal so tests can verify the launch-preparation handoff without requesting
    /// permissions or activating the device audio session.
    func prepareSpeechRecognitionIfNeeded(for generation: Int) async throws -> Bool {
        if !(await speechAssetPreparer.isReady(for: Self.recognitionLocale)) {
            state = .preparingSpeechRecognition
            try await speechAssetPreparer.prepare(locale: Self.recognitionLocale)
        }

        return isCurrentSessionStart(generation)
    }

    /// Prepares a fresh recognizer session and starts consuming its result stream. Called once
    /// per *utterance* (not once per app session) — see the P1 fix in PR #2's review: VAD end
    /// events must actually finish the current recognition and restart a new one, not just
    /// change UI state while buffers keep flowing into a single continuous stream.
    /// Internal so tests can prime the recognizer without going through beginListening()'s
    /// permission/AVAudioSession calls.
    @discardableResult
    func beginUtteranceRecognition() async throws -> AVAudioFormat? {
        let format = try await recognizer.prepare(locale: Self.recognitionLocale)
        let resultStream = try await recognizer.start()
        isAcceptingAudio = true

        // Retire the previous generation's consumer. This is best-effort hygiene, not the
        // correctness guarantee — AsyncStream's `for await` doesn't stop on cancellation by
        // itself, which is exactly why the generation check below is what actually matters.
        recognitionTask?.cancel()
        currentUtteranceGeneration += 1
        let generation = currentUtteranceGeneration
        finalResultState = .awaiting

        recognitionTask = Task { [weak self] in
            guard let self else { return }
            for await result in resultStream {
                guard !Task.isCancelled, self.isCurrentGeneration(generation) else { return }
                if result.isFinal {
                    self.finalResultState = .received
                    self.finalResultSignal?.finish()
                }
                await self.handleRecognition(result: result)
            }
            guard !Task.isCancelled, self.isCurrentGeneration(generation),
                  self.finalResultState == .awaiting else { return }
            self.finalResultState = .streamEnded
            self.finalResultSignal?.finish()
        }
        return format
    }

    private func isCurrentGeneration(_ generation: Int) -> Bool {
        generation == currentUtteranceGeneration
    }

    /// Internal so tests can drive the capture pipeline with synthetic buffers and a real
    /// `VoiceActivityDetector`, without a real `AudioCaptureService`/`AVAudioEngine` tap.
    func handleCaptured(buffer: AVAudioPCMBuffer, detector: VoiceActivityDetector) async {
        guard finalizingUtteranceGeneration == nil else { return }
        let generation = currentUtteranceGeneration
        let event = await detector.process(buffer)
        guard finalizingUtteranceGeneration == nil, isCurrentGeneration(generation) else { return }

        switch event {
        case .speechStarted:
            if case .resolved = state {
                isResolvedDisplayFollowUp = true
            } else {
                isResolvedDisplayFollowUp = false
            }
            let isCandidateSelectionCommand = isProtectedCandidateDisplay(state)
                && isDisplaySettleActive
            if isCandidateSelectionCommand {
                pauseDisplaySettleTimer()
            }
            isUserSpeaking = true
            utteranceStartedAt = Date()
            // Flush the buffered lead-in (which includes the voiced audio that made VAD
            // trigger) ahead of the live stream, so the word's onset isn't clipped.
            if isAcceptingAudio {
                for buffered in preRoll.drain() {
                    try? await recognizer.append(buffered)
                }
                try? await recognizer.append(buffer)
            }
            switch state {
            case .listening:
                state = .hearing
            case .resolved:
                // Keep the definition visible until VAD confirms this is a full utterance.
                // A sub-minimum noise burst will be discarded without clearing the result.
                break
            case .ambiguous:
                if !isCandidateSelectionCommand {
                    state = .hearing
                }
            default:
                break
            }

        case .speechEnded, .maxDurationReached:
            let isCandidateSelectionCommand = isProtectedCandidateDisplay(state)
                && isDisplaySettleActive
            let isResolvedDisplayUtterance = isResolvedDisplayFollowUp
                && isResolvedDisplay(state)
            isUserSpeaking = false
            guard state == .hearing
                    || isCandidateSelectionCommand
                    || isResolvedDisplayUtterance else { return }
            if !isCandidateSelectionCommand {
                state = .processing
            }
            if isCandidateSelectionCommand, isProtectedCandidateDisplay(state) {
                scheduleFinalTranscriptFallback()
            }
            await finishUtteranceAndRestart(lastBuffer: buffer)

        case .speechDiscarded:
            // Noise burst shorter than the configured minimum — abandon rather than finalize.
            isUserSpeaking = false
            isResolvedDisplayFollowUp = false
            utteranceStartedAt = nil
            await discardUtteranceAndRestart()
            if isProtectedCandidateDisplay(state), isDisplaySettleActive {
                scheduleDisplaySettlePeriod()
            }

        case nil:
            if isUserSpeaking {
                if isAcceptingAudio {
                    try? await recognizer.append(buffer)
                }
            } else {
                preRoll.append(buffer)
            }
        }
    }

    /// Abandons the current recognition session without finalizing (used for sub-minimum
    /// noise bursts). The generation check in `beginUtteranceRecognition()` makes any
    /// stragglers from the cancelled session inert.
    private func discardUtteranceAndRestart() async {
        utteranceRestartCount += 1
        AppLogger.speech.info(
            "Restarting recognition after VAD speechDiscarded; restart #\(self.utteranceRestartCount, privacy: .public)"
        )
        isAcceptingAudio = false
        await recognizer.cancel()

        guard isSessionActive else { return }

        do {
            try await beginUtteranceRecognition()
            if state == .hearing { state = .listening }
        } catch let error as AppError {
            await enterRecoverableError(error)
        } catch {
            await enterRecoverableError(.audioEngineFailure(String(describing: error)))
        }
    }

    /// Internal — this is the method under test for PR #5's restart-race regression test.
    func finishUtteranceAndRestart(lastBuffer: AVAudioPCMBuffer? = nil) async {
        guard finalizingUtteranceGeneration == nil else { return }
        let generation = currentUtteranceGeneration
        finalizingUtteranceGeneration = generation
        defer {
            if finalizingUtteranceGeneration == generation {
                cancelUtteranceFinalization()
            }
        }

        let shouldAppendLastBuffer = isAcceptingAudio
        isAcceptingAudio = false
        if shouldAppendLastBuffer, let lastBuffer {
            try? await recognizer.append(lastBuffer)
        }
        guard finalizingUtteranceGeneration == generation else { return }

        utteranceRestartCount += 1
        AppLogger.speech.info(
            "Restarting recognition after finalized utterance; restart #\(self.utteranceRestartCount, privacy: .public)"
        )
        do {
            try await recognizer.finish()
        } catch {
            AppLogger.speech.error("Failed to finish utterance: \(String(describing: error), privacy: .public)")
        }

        // Bail if the session was stopped/interrupted while we were awaiting finish() above.
        // Deliberately NOT checking `state` here: a late final result can legitimately move
        // state from .processing to .resolved/.ambiguous while finish() is still in flight,
        // and that must NOT be read as "don't restart" — restarting recognition is orthogonal
        // to whatever got displayed.
        guard isSessionActive, finalizingUtteranceGeneration == generation else { return }

        if state == .processing {
            await waitForOrdinaryFinalResult()
            guard isSessionActive, finalizingUtteranceGeneration == generation else { return }
            if state == .processing, finalResultState != .received {
                recognitionTask?.cancel()
                partialTranscript = ""
                utteranceStartedAt = nil
                isResolvedDisplayFollowUp = false
                state = .listening
                AppLogger.speech.info("No final transcript for lookup; resuming listening")
            }
        }

        do {
            try await beginUtteranceRecognition()
        } catch let error as AppError {
            await enterRecoverableError(error)
        } catch {
            await enterRecoverableError(.audioEngineFailure(String(describing: error)))
        }
    }

    private func waitForOrdinaryFinalResult() async {
        guard finalResultState == .awaiting else { return }
        let (stream, signal) = AsyncStream<Void>.makeStream()
        finalResultSignal = signal
        let grace = configuration.ordinaryFinalResultGraceMilliseconds
        let timeout = Task {
            try? await Task.sleep(for: .milliseconds(grace))
            signal.finish()
        }
        // Finalization and result delivery are separate operations in SpeechAnalyzer.
        for await _ in stream {}
        timeout.cancel()
    }

    private func cancelUtteranceFinalization() {
        finalResultSignal?.finish()
        finalResultSignal = nil
        finalizingUtteranceGeneration = nil
    }

    /// A recognizer-restart failure mid-session used to leave `audioCapture`'s tap installed
    /// (only the recognizer side had failed), so retrying from this state hit
    /// `AudioCaptureService.installTap` on an already-tapped bus and could terminate the
    /// process. `AudioCaptureService.start()` now also self-heals (PR #7 round-2 review, P1),
    /// but stopping capture here too keeps the ViewModel's own state consistent with what's
    /// actually still running.
    ///
    /// Also retires the previous generation's recognizer session (PR #7 round-3 review, P1):
    /// when `beginUtteranceRecognition()` fails inside `finishUtteranceAndRestart()` /
    /// `discardUtteranceAndRestart()`, its `prepare()` throws before `currentUtteranceGeneration`
    /// is bumped, so the *old* generation's consumer task is still alive and still considered
    /// "current". A late final result on that old stream would then run `handleRecognition()`
    /// and overwrite the `.recoverableError` state set below with `.resolved`/`.listening`.
    /// Cancelling the task alone isn't enough — `for await` doesn't stop on cancellation by
    /// itself — so the generation is bumped too, which is what the consumer's guard actually
    /// checks. Bumping/cancelling before the `await`s below closes the race: nothing can
    /// interleave between the bump and the check on this actor-isolated (`@MainActor`) type.
    private func enterRecoverableError(_ error: AppError) async {
        cancelDisplaySettlePeriod()
        cancelUtteranceFinalization()
        activeSessionStartGeneration = nil
        isSessionActive = false
        isAcceptingAudio = false
        isResolvedDisplayFollowUp = false
        recognitionTask?.cancel()
        recognitionTask = nil
        currentUtteranceGeneration += 1
        await recognizer.cancel()
        await audioCapture.stop()
        state = .recoverableError(error)
    }

    /// Internal so tests can drive resolution without a real VAD/audio pipeline.
    func handleRecognition(result: SpeechRecognitionResult) async {
        guard result.isFinal else {
            partialTranscript = result.text
            return
        }

        if let startedAt = utteranceStartedAt {
            let latency = Date().timeIntervalSince(startedAt) * 1000
            lastUtteranceLatencyMilliseconds = latency
            AppLogger.speech.info("Utterance latency: \(latency, privacy: .public) ms")
        }
        utteranceStartedAt = nil
        let isCandidateSelectionCommand = isProtectedCandidateDisplay(state)
            && isDisplaySettleActive
        let acceptsResolvedDisplayExitCommand: Bool
        if case .resolved = state {
            acceptsResolvedDisplayExitCommand = true
        } else {
            acceptsResolvedDisplayExitCommand = isResolvedDisplayFollowUp
        }
        isResolvedDisplayFollowUp = false

        guard !result.text.isEmpty else {
            partialTranscript = ""
            if let voiceSelectableCandidates {
                state = .ambiguous(voiceSelectableCandidates)
            } else if state == .processing {
                state = .listening
            }
            if isCandidateSelectionCommand, isProtectedCandidateDisplay(state) {
                scheduleDisplaySettlePeriod()
            }
            return
        }

        recordFinalTranscript(result.text)
        partialTranscript = ""

        if (isCandidateSelectionCommand || acceptsResolvedDisplayExitCommand),
           sessionExitCommandParser.matches(result.text) {
            leaveSettledDisplay()
            return
        }

        if let candidates = voiceSelectableCandidates,
           let selectionIndex = candidateSelectionParser.parse(result.text) {
            guard candidates.indices.contains(selectionIndex) else {
                state = .ambiguous(candidates)
                return
            }
            await selectCandidate(candidates[selectionIndex])
            return
        }

        if voiceSelectableCandidates != nil {
            clearPendingAIRescue()
            state = .processing
        }
        await resolve(transcript: result.text, alternatives: result.alternatives)
    }

    private func recordFinalTranscript(_ transcript: String) {
        finalTranscripts.append(transcript)
        // `configuration.maximumTranscriptHistoryCount` is a mutable var on a struct passed
        // in at init, so its `>= 1` invariant from that init isn't guaranteed to still hold
        // here — clamp again rather than trust it, since removeFirst(overflow) traps if
        // overflow ever exceeded the array's count.
        let limit = max(1, configuration.maximumTranscriptHistoryCount)
        let overflow = finalTranscripts.count - limit
        if overflow > 0 {
            finalTranscripts.removeFirst(overflow)
        }
    }

    private func resolve(transcript: String, alternatives: [String]) async {
        let intent = commandParser.parse(transcript, mode: .auto)
        let input = CandidateResolutionInput(
            transcript: transcript,
            alternateTranscripts: alternatives,
            intent: intent,
            mode: .auto,
            pageWords: pageWords,
            recentWords: recentResolvedWords
        )

        do {
            switch try await candidateResolver.resolve(input) {
            case .autoAccept(let candidate):
                clearPendingAIRescue()
                await accept(candidate)
            case .showCandidates(let candidates), .needsAI(let candidates):
                state = .ambiguous(candidates)
                voiceSelectableCandidates = candidates
                prepareAIRescue(input: input, candidates: candidates)
                if canAskAI, let pendingAIRequest,
                   aiRescueService.shouldAutomaticallyResolve(pendingAIRequest) {
                    await askAI()
                }
            case .retry:
                clearPendingAIRescue()
                if state == .processing { state = .listening }
            }
        } catch let error as DictionaryDatabaseError {
            await enterRecoverableError(error.appError)
        } catch {
            AppLogger.speech.error("Candidate resolution failed: \(String(describing: error), privacy: .public)")
            if state == .processing { state = .listening }
        }
    }

    private func accept(_ candidate: WordCandidate) async {
        do {
            guard let entry = try await dictionary.lookup(candidate.normalizedWord) else {
                state = .listening
                return
            }

            recentResolvedWords.insert(candidate.normalizedWord, at: 0)
            if recentResolvedWords.count > 5 {
                recentResolvedWords.removeLast(recentResolvedWords.count - 5)
            }
            state = .resolved(entry)
        } catch let error as DictionaryDatabaseError {
            await enterRecoverableError(error.appError)
        } catch {
            await enterRecoverableError(.dictionaryQueryFailed)
        }
    }

    private func dictionaryAppError(for error: Error) -> AppError {
        (error as? DictionaryDatabaseError)?.appError ?? .dictionaryQueryFailed
    }

    private func prepareAIRescue(
        input: CandidateResolutionInput,
        candidates: [WordCandidate]
    ) {
        aiRequestGeneration += 1
        pendingAIRequest = AIWordResolutionRequest(
            mode: input.mode,
            transcript: input.transcript,
            candidates: candidates.map {
                AIWordCandidate(word: $0.normalizedWord, score: $0.finalScore)
            },
            contextSentence: localContextSentence(for: candidates)
        )
        canAskAI = aiRescueService.hasCredential()
        aiStatusError = nil
    }

    func localContextSentence(for candidates: [WordCandidate]) -> String? {
        guard aiRescueService.allowsTextContextUpload, let pageContext else { return nil }

        for candidate in candidates {
            guard let sentence = pageContext.sentences(containing: candidate.normalizedWord).first else {
                continue
            }
            return String(sentence.text.prefix(AIConfiguration.default.maximumContextCharacters))
        }
        return nil
    }

    private func clearPendingAIRescue() {
        aiRequestGeneration += 1
        pendingAIRequest = nil
        voiceSelectableCandidates = nil
        canAskAI = false
        isAIRequestInFlight = false
        aiStatusError = nil
    }

    private func updateDisplaySettlePeriod(for state: ReadingSessionState) {
        if isProtectedCandidateDisplay(state) {
            scheduleDisplaySettlePeriod()
        } else {
            cancelDisplaySettlePeriod()
        }
    }

    private func isProtectedCandidateDisplay(_ state: ReadingSessionState) -> Bool {
        switch state {
        case .ambiguous:
            true
        default:
            false
        }
    }

    private func isResolvedDisplay(_ state: ReadingSessionState) -> Bool {
        if case .resolved = state { return true }
        return false
    }

    private func scheduleDisplaySettlePeriod() {
        scheduleDisplayTimeout(
            milliseconds: configuration.settledDisplayMilliseconds,
            description: "Display settle period"
        )
    }

    private func scheduleFinalTranscriptFallback() {
        scheduleDisplayTimeout(
            milliseconds: configuration.finalTranscriptFallbackMilliseconds,
            description: "Final transcript fallback"
        )
    }

    private func scheduleDisplayTimeout(milliseconds: Int, description: String) {
        displaySettleTask?.cancel()
        guard !isAIRequestInFlight else {
            displaySettleTask = nil
            isDisplaySettleActive = true
            AppLogger.speech.debug(
                "Display settle timer remains paused while an AI request is in flight"
            )
            return
        }
        isDisplaySettleActive = true
        AppLogger.speech.debug(
            "\(description, privacy: .public) scheduled for \(milliseconds, privacy: .public) ms"
        )
        displaySettleTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(milliseconds))
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            self?.displaySettlePeriodExpired()
        }
    }

    private func pauseDisplaySettleTimer() {
        displaySettleTask?.cancel()
        displaySettleTask = nil
        AppLogger.speech.debug("Display settle timer paused for an active interaction")
    }

    private func cancelDisplaySettlePeriod() {
        displaySettleTask?.cancel()
        displaySettleTask = nil
        isDisplaySettleActive = false
    }

    private func displaySettlePeriodExpired() {
        guard isDisplaySettleActive,
              isProtectedCandidateDisplay(state),
              !isAIRequestInFlight else {
            if isAIRequestInFlight {
                AppLogger.speech.debug(
                    "Ignoring display settle expiry while an AI request is in flight"
                )
            }
            return
        }
        AppLogger.speech.info("Display settle period expired; resuming free listening")
        clearPendingAIRescue()
        partialTranscript = ""
        state = .listening
    }

    private func leaveSettledDisplay() {
        AppLogger.speech.info("Voice command exited the settled display")
        clearPendingAIRescue()
        partialTranscript = ""
        state = .listening
    }

    private func observeInterruptions() {
        interruptionTask = Task { [weak self] in
            guard let self else { return }
            for await event in self.interruptionHandler.events() {
                await self.handle(interruption: event)
            }
        }
    }

    /// Internal so tests can drive it directly without posting real AVAudioSession notifications.
    func handle(interruption event: AudioInterruptionEvent) async {
        guard !isCameraPresentationActive else {
            AppLogger.session.debug(
                "Ignoring AVAudioSession event during explicitly managed camera presentation"
            )
            return
        }

        switch event {
        case .began:
            // Captured from `isSessionActive`, not `state`: a session stays active while
            // `.resolved`/`.ambiguous` is on screen (PR #5 intentionally leaves the mic live
            // then), so checking `state` here missed exactly those two common cases and
            // silently dropped auto-resume after an interruption (PR #5 review, round 2).
            wasListeningBeforeInterruption = isSessionActive
            await suspendActiveSession(
                stateAfterSuspension: .paused,
                deactivatesAudioSession: false
            )
        case .endedShouldResume:
            if wasListeningBeforeInterruption, let generation = activeSessionStartGeneration {
                await beginListening(for: generation)
            }
        case .endedShouldNotResume:
            state = .paused
        case .routeChanged:
            break
        }
    }

    private func suspendActiveSession(
        stateAfterSuspension: ReadingSessionState,
        deactivatesAudioSession: Bool
    ) async {
        cancelDisplaySettlePeriod()
        cancelUtteranceFinalization()
        isSessionActive = false
        recognitionTask?.cancel()
        recognitionTask = nil
        currentUtteranceGeneration += 1
        isAcceptingAudio = false
        isUserSpeaking = false
        isResolvedDisplayFollowUp = false
        utteranceStartedAt = nil
        preRoll.removeAll()
        await audioCapture.stop()
        await recognizer.cancel()
        if deactivatesAudioSession {
            await audioSession.deactivate()
        }
        vad = nil
        state = stateAfterSuspension
    }
}
