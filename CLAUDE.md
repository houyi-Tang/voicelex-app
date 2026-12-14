# CLAUDE.md — VoiceLex iOS

VoiceLex is a local-first, AI-optional voice dictionary iPhone app for English readers.
The user looks up unfamiliar words by **speaking them, spelling them letter-by-letter, or photographing the page** — without leaving the reading state.
Full PRD: `docs/VoiceLex_PRD.md` (Chinese). Always follow the PRD when it conflicts with your assumptions.

## Tech Stack

- Swift 6, SwiftUI, async/await (NO completion-handler pyramids)
- Frameworks: Speech (iOS 26 SpeechAnalyzer preferred, SFSpeechRecognizer fallback), AVFoundation, Vision (OCR), SwiftData, Security/Keychain
- Target: iPhone, iOS 26+, personal device install first (App Store later)
- No third-party dependencies unless explicitly approved (see Rules below)

## Project File Rules (CRITICAL)

- **NEVER modify any `.pbxproj` file directly.** Not even to add a file reference.
- This project uses **folder references (blue folders)** — just create Swift files in the correct directory and they are picked up automatically.
- If a file must be registered manually, create the file, then STOP and tell me; I will add it in Xcode myself.
- Never touch: `*.xcodeproj/`, `*.xcworkspace/`, `xcuserdata/`, provisioning profiles, entitlements — unless I explicitly ask.

## Architecture Rules (from PRD §16, §18)

1. Layered architecture. Views NEVER call Speech / Vision / Keychain / URLSession directly — always go through Infrastructure wrappers.
2. All system frameworks are wrapped behind protocols in `Infrastructure/`:
   - `SpeechRecognizing` (SpeechAnalyzer / SFSpeechRecognizer / Mock)
   - `TextRecognizing` (Vision OCR / Mock)
   - `SecureStoring` (Keychain / Mock)
   - `AIProviding` (Anthropic / OpenAI / Mock)
3. Protocol + Mock FIRST, real implementation second. Every module must be testable without a device.
4. All tunable thresholds (VAD timings, confidence cutoffs, AI trigger policy) live in `Configuration/` structs — never hardcoded inline.
5. Audio state management uses an `actor` or explicit serial isolation. No data races.
6. Each phase must leave the project in a compiling, runnable state. Never generate the whole app in one pass.
7. **Pure logic vs. system-framework code — where it lives** (convention established during Phase 0, Tasks 2–4):
   - Anything that imports a system framework (Speech, Vision, AVFoundation, Security, URLSession) — including the protocol conformance itself — lives in the **App target**, under `Infrastructure/<Area>/`. This is what Rule 2 above is about.
   - Anything that's pure Swift with no system-framework dependency (domain models, enums, parsing/normalization/scoring logic) lives in the **`VoiceLexCore` local Swift package** (`Sources/VoiceLexCore/Domain/...`), with tests in `Tests/VoiceLexCoreTests/` run via `swift test` — no simulator/device boot needed, so this is where the bulk of unit-test coverage should sit.
   - Example already in place: `SpeechRecognizing`/`AppleSpeechAnalyzerService` (Speech.framework) are App-target Infrastructure; `CommandParser`/`SpellingParser`/`CandidateResolver`/`DictionaryEntry` (no framework dependency) are in `VoiceLexCore`.
   - Applies going forward: Task 5's OCR/text-recognition wrapper (`TextRecognizing`, Vision-backed service) is App-target Infrastructure; Task 5's `PageContext`/`OCRLine`/`PageToken`/tokenization/hyphenation-merge logic belongs in `VoiceLexCore` instead.
   - `VoiceLexCore` must be added as a package dependency on the `VoiceLex` target once (Xcode UI: File → Add Package Dependencies → Add Local...) — this touches pbxproj, so it's a manual/one-agent-does-it-once step, not something to redo per task once it's linked on `main`.

## Privacy & Security Rules (non-negotiable)

- API keys ONLY in iOS Keychain. Never in source, previews, test fixtures, logs, or UserDefaults.
- Never persist raw audio to disk. Keep only the current utterance buffer in memory; release after each query.
- Page photos are not persisted by default; only the extracted PageContext (text + word positions) is kept.
- AI calls upload the minimum payload (candidate list / one local sentence), never the full page, never automatically.
- The app must be FULLY functional with no API key (local-only mode). Every AI code path needs a local fallback.
- Do not add Firebase, analytics SDKs, ad SDKs, accounts, or servers. Ever.

## Coding Conventions

- One type per file; file name = type name.
- Domain models are `Codable` value types where possible.
- State machine per PRD §5.4 (`ReadingSessionState`): idle / requestingPermission / preparingSpeechRecognition / listening / hearing / processing / resolved / ambiguous / recoverableError / paused.
- User-visible strings must be localized in English and Simplified Chinese through the app's String Catalog; keep them short (screen is read at arm's length; word 32–44pt, Chinese gloss 24–30pt).
- Errors: typed `AppError` enum, never `fatalError` in production paths, never silently swallow.

## Build & Test

- Build: use XcodeBuildMCP tools (`mcp__xcodebuildmcp__build_sim_name_proj` etc.) if that MCP server is connected in this session; otherwise fall back to raw `xcodebuild -scheme VoiceLex -destination 'platform=iOS Simulator,name=iPhone 16'`.
- Simulator: iPhone 16 / iOS 26 for UI and logic work.
- **Mic, camera, and speech recognition DO NOT work in the simulator.** For those, write the code + unit tests with Mocks, then STOP and give me a numbered on-device test checklist. I run it on my iPhone and paste back results/errors.
- Run unit tests after every module: spell parser, word/spell command parsing, letter-homophone table (bee→B, see/sea→C, why→Y, you→U...), "double L" handling, edit distance, page-context boosting, AI JSON validation, Keychain CRUD.
- Test target must include: no-API-key path, network-failure path, audio-interruption path.
- **`VoiceLexTests` (XCTest, App target) exists as of Task 7's PR #5 fixes** — run via `xcodebuild test -scheme VoiceLex -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:VoiceLexTests`. Use this for `ReadingSessionViewModel`/coordinator-level logic that needs `MockSpeechRecognizer` + a real `SpeechRecognitionResult` shape, as opposed to `VoiceLexCoreTests` (`swift test`) for framework-independent `VoiceLexCore` logic. `beginUtteranceRecognition()`, `finishUtteranceAndRestart()`, `handleRecognition(result:)`, and `isSessionActive` on `ReadingSessionViewModel` are `internal` (not `private`) specifically so tests can drive them directly without going through the permission/AVAudioSession flow in `beginListening()`.

## Collaboration Workflow (Claude Code + Codex CLI)

This repo is worked on by two AI coding tools in separate git worktrees, coordinated through `TASKS.md`:

1. Before starting any task, open `TASKS.md`, claim an unclaimed row (set status to `in-progress`, fill in your name), commit that small change to `main`.
2. Do the work on a branch named `claude/<task-slug>` (or `codex/<task-slug>` for Codex), in your dedicated worktree — never on `main` directly.
3. Push the branch and open a PR (`gh pr create`) instead of merging yourself. The user reviews and merges.
4. Mark the `TASKS.md` row `done` after the PR is merged.
5. Never work on a task another agent has already claimed as `in-progress`.

## Current Phase

> Update this section as we progress.

**Phase 0 — Tech validation: Tasks 1–26 are all merged to `main` (as of 2026-07-26). Phase 0 is code-complete but NOT signed off — it stays open until a full device pass validates the fixes from Tasks 19–26, and until the real OpenAI/DeepSeek `Ask AI` failure is finally diagnosed.**

What landed after the 2026-07-20 device pass: settle-period + voice exit commands (19), AI diagnostics logging (20), live Settings localization + numeric daily-limit entry (21), Chinese-only definition display (22), common-sense-first sense ordering (23), settle-period deadlock + noisy-room VAD fixes (24), iOS 26 number-pad Done accessory (25), and a dictionary-source replacement evaluation that decided to retain FreeDict (26).

**Still open, tracked as tasks, not yet fixed:**
- **Task 20's actual root cause is still unknown.** Only the diagnostics landed. Real `Ask AI` calls with real OpenAI and DeepSeek keys still failed with a generic "provider rejected" as of the last device pass; the new `AppLogger.ai` logging (category `ai`) exists specifically so the next device repro can reveal the real HTTP status/body. Do not consider Task 20 finished until that log is captured and the cause is fixed.
- **Task 27** — `ReadingSessionViewModel.finalTranscripts` grows unbounded for the app's lifetime (never trimmed, not even by `stopSession()`), plus an unexplained one-off `Terminated due to memory issue` OOM that has no repro. A `SpeechAnalyzer` leak was measured and **ruled out** (40 instances: 20.2 MB → 25.2 MB) — don't re-investigate that hypothesis.
- **Task 28** — the App target still builds with `SWIFT_VERSION = 5.0` and no `SWIFT_STRICT_CONCURRENCY`, so the "Swift 6" in this file's Tech Stack is not actually enforced on the audio/speech actors. `VoiceLexCore` genuinely is Swift 6. Compiling the App in Swift 6 mode currently leaves 2 errors, both the compiler's own region-isolation limitation around passing non-`Sendable` `AVAudioPCMBuffer` across actors.

Note for anyone adding a stateless helper type: this project sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, which silently binds new types to `@MainActor`. `AppLogger` and `AppLocalization` are both explicitly `nonisolated` because they hold no mutable state and are called from actor-isolated infrastructure code and from `AppError`'s `nonisolated` `LocalizedError` conformance.

`VoiceLexCore` remains the home for pure parsing/domain logic; system-framework wrappers and coordinator behavior remain in the App target.

**On-device verification of Task 1 (2026-07-16, iPhone 17 Pro Max, iOS 26):**
- **Regressions found 2026-07-19 on iOS 26.5.2, all now fixed and device-verified:** Task 11 / PR #11 fixed the repeated speech-model installation loop. Task 12 / PR #12 fixed format-safe normalized RMS handling after SpeechAnalyzer negotiated Int16 audio. Task 13 / PR #13 replaced the fixed end threshold with adaptive (ambient-relative) end detection. Task 14 / PR #14 moved Apple-managed asset preparation to app launch (literal IPA bundling is unavailable in the iOS 26.5 SDK surface — verified against the actual `Speech.swiftinterface`), plus added session-generation-guarded cancellation so a Cancel tap during preparation can't be stranded.
- **Full pipeline re-verified end-to-end (2026-07-19, iPhone 16 Pro, iOS 26.5.2), after Tasks 11–14 all landed:**
  - Proactive model preparation: confirmed completing automatically at app launch (`Proactive speech asset preparation completed`), before any Start tap — Task 14 working as designed, no more lazy-download-on-Start.
  - Adaptive VAD onset/end: confirmed via live log math — e.g. one utterance measured ambient 0.003078, speech reference 0.018440, computed end threshold 0.008455 (= ambient + (reference − ambient) × 0.35, matching `endSpeechEnergyDropRatio`), and correctly fired `.speechEnded` once trailing energy dropped below that adaptive line. Onset also confirmed clean (0.0206 RMS crossed the 0.005 fixed onset floor).
  - Restart loop reuses installed/reserved assets across utterances (`Reusing installed and reserved speech assets for en_US`) — no repeated downloads.
  - Utterance latency measured ~948ms (speech end → resolved result) — acceptable.
  - Definitions and candidate resolution: correct, using in-stub-dictionary test words (`corridor`, `melancholy`, `melody`, `courage`, `chaos`, `curious`, `fascinate`, etc. — `StubDictionaryProvider` is a ~112-word hand-authored test dictionary, not a full dictionary; words outside it silently fall back to `.listening` with no definition, which is expected per Task 3's scope, not a bug).
  - **Two known minor limitations, not blocking:** (1) very occasionally an utterance fails to end promptly (gradual decrescendo / sustained noise edge case flagged in the PR #13 review — bounded by `maximumUtteranceMilliseconds` at 7s either way, tunable via `endSpeechEnergyDropRatio` if it becomes bothersome); (2) Apple's on-device model occasionally confuses similar consonants (e.g. d/t) in addition to the previously-noted L/R confusion — same class of accuracy gap, expected to be corrected by Task 4's candidate resolver + page-context matching rather than fixed at the recognition layer.
- Mic + speech recognition permission prompts: pass.
- Live partial → final transcription: pass, confirmed against real speech (multiple utterances captured correctly in sequence).
- Restart loop (VAD-driven finish/restart per utterance): pass.
- Audio interruption (phone call) auto-resume: pass.
- Continuous soak: **verified, 30 minutes continuous run**, spot-checked periodically (listening state confirmed active throughout) — stable, no crashes, no stuck states.
- ~~Also noted: `ReadingSessionView`'s history `List` uses `id: \.self` on transcript strings — duplicate transcripts will trigger a SwiftUI "ID occurs multiple times" warning.~~ Fixed since: it now keys on `\.offset` of the enumerated array, so duplicate transcripts are fine.

Later phases (do not start early): Phase 1 local MVP → Phase 2 Camera Context → Phase 3 AI BYOK → Phase 4 productization.

## Deliverable Format (per module)

When you finish a module, provide:
1. File list (paths)
2. Key design decisions in 2–3 sentences
3. Any Xcode-side manual steps I must do (capabilities, Info.plist keys, signing)
4. On-device test steps (numbered)
5. Known limitations

## Things You Must Ask Before Doing

- Adding ANY third-party dependency (state purpose, license, size, and why a system framework can't do it)
- Changing the public shape of a protocol in `Infrastructure/`
- Anything that writes outside the project directory
- Bumping deployment target or changing signing settings
