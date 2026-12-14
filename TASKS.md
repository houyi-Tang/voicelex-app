# TASKS.md — VoiceLex Task Board

Shared coordination file for Claude Code and Codex CLI working in separate worktrees. See `CLAUDE.md` → "Collaboration Workflow" for the process.

**Rules:**
- Before starting a task, claim it: set status to `in-progress` and fill in your name (`claude` / `codex`). Commit this change to `main` first.
- Never start a task another agent has already claimed as `in-progress` or `in-review`.
- When you open a PR, set status to `in-review` and fill in the PR column.
- After the task's PR is merged, set status to `done`.
- If a task turns out to be too big, split it into new rows instead of leaving it half-finished.

| # | Task | Branch | Owner | Status | PR |
|---|------|--------|-------|--------|----|
| 1 | Speech Prototype (mic + speech permissions, live transcription, VAD, restart loop, interruption handling) | `claude/phase0-speech-prototype` | claude | done | [#2](https://github.com/houyi-Tang/voicelex/pull/2) |
| 2 | Spell Parser (spell command parsing, letter-homophone table, "double L" handling) | `codex/phase0-spell-parser` | codex | done | [#1](https://github.com/houyi-Tang/voicelex/pull/1) |
| 3 | Dictionary Stub (100–500 word test dictionary, lookup interface, candidate list) | `claude/phase0-dictionary-stub` | claude | done | [#3](https://github.com/houyi-Tang/voicelex/pull/3) |
| 4 | Candidate Resolver (local scoring framework, no phonetic algorithm yet) | `codex/phase0-candidate-resolver` | codex | done | [#4](https://github.com/houyi-Tang/voicelex/pull/4) |
| 5 | Camera OCR (single photo → PageContext) | `codex/phase0-camera-ocr` | codex | done | [#6](https://github.com/houyi-Tang/voicelex/pull/6) |
| 6 | AI BYOK (Provider abstraction, Keychain, settings screen, test connection) | `codex/phase0-ai-byok` | codex | done | [PR #9](https://github.com/houyi-Tang/voicelex/pull/9) |
| 7 | Integrate VoiceLexCore into App (link package into VoiceLex target; wire CommandParser + StubDictionaryProvider + CandidateResolver into ReadingSessionViewModel so the app actually resolves and displays definitions, not just raw transcript) | `claude/phase0-integrate-candidate-resolution` | claude | done | [#5](https://github.com/houyi-Tang/voicelex/pull/5) |
| 8 | Retrospective fixes from Codex re-review of PRs 1–4 (AudioCaptureService tap leak on failed start; VAD minimum-utterance + pre-roll enforcement with tests; StubDictionaryProvider forms indexing) | `claude/phase0-retrospective-fixes` | claude | done | [#7](https://github.com/houyi-Tang/voicelex/pull/7) |
| 9 | Integrate PageContext with candidate resolution (`PageContext.uniqueWords` → `CandidateResolutionInput.pageWords`) | `codex/phase0-page-context-integration` | codex | done | [PR #8](https://github.com/houyi-Tang/voicelex/pull/8) |
| 10 | Multi-provider AI BYOK (friendly provider picker + API-key-only setup; OpenAI Responses plus reusable OpenAI-compatible Chat adapter for DeepSeek, Qwen/Bailian, Kimi, and Custom; per-provider Keychain credentials and capability gating; upload at most one local sentence, never audio or images) | `codex/phase0-multi-provider-ai` | codex | done | [PR #10](https://github.com/houyi-Tang/voicelex/pull/10) |
| 11 | Speech model lifecycle fix (stop repeated asset install/reservation during utterance restarts; add SpeechAnalyzer and VAD restart diagnostics) | `codex/phase0-speech-model-lifecycle` | codex | done | [PR #11](https://github.com/houyi-Tang/voicelex/pull/11) |
| 12 | Int16 VAD regression fix (format-safe normalized RMS calculation and real-pipeline regression coverage) | `codex/phase0-vad-int16` | codex | done | [PR #12](https://github.com/houyi-Tang/voicelex/pull/12) |
| 13 | Adaptive VAD end-of-speech detection (relative energy drop from recent speech level, not a single fixed absolute threshold) | `codex/phase0-adaptive-vad` | codex | done | [PR #13](https://github.com/houyi-Tang/voicelex/pull/13) |
| 14 | Proactive speech-model installation (trigger `AssetInventory` install/reserve at app launch instead of lazily on first Start tap; investigate whether true bundling is even possible) | `codex/phase0-proactive-speech-assets` | codex | done | [PR #14](https://github.com/houyi-Tang/voicelex/pull/14) |
| 15 | UI localization (English + Chinese, user-selectable; updates CLAUDE.md's "user-visible strings in English" convention) | `codex/phase0-ui-localization` | codex | done | [PR #15](https://github.com/houyi-Tang/voicelex/pull/15) |
| 16 | Voice-driven candidate selection (parse ordinal commands like "the first one" / "第一个" while `.ambiguous` is showing) | `codex/phase0-voice-candidate-selection` | codex | done | [PR #16](https://github.com/houyi-Tang/voicelex/pull/16) |
| 17 | Multi-sense Chinese-first definitions (render `entry.senses` beyond `.first`; enrich stub dictionary with multiple senses for ambiguous/common words) | `codex/phase0-multi-sense-definitions` | codex | done | [PR #17](https://github.com/houyi-Tang/voicelex/pull/17) |
| 18 | Real offline dictionary (licensed English-Chinese data-source audit; build-time import into bundled read-only SQLite; replace the App's default stub provider; large-dataset correctness and performance tests) | `codex/phase0-real-offline-dictionary` | codex | done | [PR #18](https://github.com/houyi-Tang/voicelex/pull/18) |
| 19 | Ambiguous/resolved-state settle period + voice quit commands (candidates must not be interrupted by incidental sound; add explicit voice quit/next commands; broaden ordinal grammar) | `codex/phase0-state-settle-commands` | codex | done | [PR #19](https://github.com/houyi-Tang/voicelex/pull/19) |
| 20 | AI request diagnostics + real-failure investigation (both OpenAI and DeepSeek reject real requests with generic "provider rejected" despite passing Test Connection; add HTTP status/body logging first, then diagnose with real data) | `claude/phase0-ai-diagnostics` | claude | done | [PR #20](https://github.com/houyi-Tang/voicelex/pull/20) |
| 21 | Settings screen fixes: language picker doesn't actually change Settings' own language (confirmed broken on device, not just unverified), plus daily request limit needs both +/- and direct numeric entry | `codex/phase0-settings-fixes` | codex | done | [PR #21](https://github.com/houyi-Tang/voicelex/pull/21) |
| 22 | Definition display options (toggle to hide English gloss and show more Chinese senses instead; separately investigate translating FreeDict's English descriptive gloss into Chinese for proper-noun/encyclopedic entries) | `codex/phase0-definition-display-options` | codex | done | [PR #24](https://github.com/houyi-Tang/voicelex/pull/24) |
| 23 | Common-sense-first ordering (FreeDict senses import in source order with no frequency weighting, so obscure/proper-noun senses like "Set" → "赛特 (Egyptian god)" can appear before the common meaning; needs a curation or heuristic pass) | `codex/phase0-common-sense-ordering` | codex | done | [PR #25](https://github.com/houyi-Tang/voicelex/pull/25) |
| 24 | Settle-period deadlock + VAD end-of-speech over-triggering (continued speech during `.resolved`/`.ambiguous` gets silently discarded forever instead of starting a new lookup; VAD ends utterances mid-word in moderately noisy rooms, discarding them as too-short) | `codex/phase0-settle-vad-fixes` | codex | done | [PR #22](https://github.com/houyi-Tang/voicelex/pull/22) |
| 25 | Daily request limit number-pad dismissal (iOS 26 real-device numeric keyboard does not render SwiftUI's shared `.keyboard` toolbar; provide a reliable visible Done action without regressing clamping or Stepper behavior) | `codex/phase0-number-pad-done` | codex | done | [PR #23](https://github.com/houyi-Tang/voicelex/pull/23) |
| 26 | Dictionary source replacement evaluation (reproducible FreeDict/Kaikki/ECDICT quality benchmark, redistribution/provenance audit, representative reading-word review, and a documented replace/retain decision; do not bundle an unapproved source) | `codex/phase0-dictionary-source-evaluation` | codex | done | [PR #26](https://github.com/houyi-Tang/voicelex/pull/26) |
| 27 | Unbounded `finalTranscripts` growth + unexplained OOM follow-up (transcript history is never trimmed for the app's lifetime; an unexplained "Terminated due to memory issue" was observed once on device and still has no repro) | `codex/phase0-transcript-history-oom` | codex | done | [PR #27](https://github.com/houyi-Tang/voicelex/pull/27) |
| 28 | Adopt Swift 6 language mode for the App target (project is on `SWIFT_VERSION = 5.0` with strict concurrency unset, so data-race diagnostics that CLAUDE.md's stated stack implies are not actually enforced) | `codex/phase0-swift-6` | codex | done | [PR #28](https://github.com/houyi-Tang/voicelex/pull/28) |
| 29 | **Ask AI silently discarded by the settle-period race** (the 10s `.ambiguous` settle timer fires mid-request, clears `pendingAIRequest`/bumps `aiRequestGeneration`, so the in-flight AI result is dropped with no result, no error, and no log — this is the real "AI doesn't work" symptom, not a provider rejection) | `codex/phase0-ai-settle-race` | codex | done | [PR #29](https://github.com/houyi-Tang/voicelex/pull/29) |
| 30 | Refresh provider model IDs and add a staleness guard (`gpt-5-mini` no longer exists — the GPT-5 series was retired; verify/refresh every preset and make a wrong/retired model ID produce a clear, actionable error instead of a generic rejection) | `codex/phase0-provider-model-refresh` | codex | done | [PR #30](https://github.com/houyi-Tang/voicelex/pull/30) |
| 31 | Candidate settle window too short + VAD end-of-speech regression (device: utterances fail to end ~5–10% of the time overall and ~50% during candidate selection; combined with the 10s window this makes spoken selection fall through to a new lookup, e.g. actually looking up "first one") | `codex/phase0-candidate-settle-vad` | codex | done | [PR #31](https://github.com/houyi-Tang/voicelex/pull/31) |
| 32 | Camera page context produces no lookup after Use Page (OCR preview looks correct, but returning to the reading screen shows the listening state and no query or definition ever happens) | `codex/phase0-camera-context-resume` | codex | done | [PR #32](https://github.com/houyi-Tang/voicelex/pull/32) |
| 33 | Daily request limit control layout + range (numeric field is too wide and collides with the stepper's minus button; the 1...50 cap is lower than the user wants) | `codex/phase0-daily-limit-layout` | codex | done | [PR #33](https://github.com/houyi-Tang/voicelex/pull/33) |
| 34 | Phase 0 final regression and device sign-off (refresh the stale Tasks 1–26 checklist for Tasks 1–33, establish a clean automated baseline, and record the final physical-device results for Tasks 29–33) | `codex/phase0-final-signoff` | codex | in-progress | — |
| 35 | Fix the startup permission crash on iOS 27.2.1 (system authorization callback runs off the main actor) | `codex/phase0-permission-callback-crash` | codex | done | [PR #34](https://github.com/houyi-Tang/voicelex/pull/34) |
| 36 | Recover from a missing final speech transcript during ordinary lookup instead of getting stuck on "Looking up word" | `codex/phase0-lookup-finalization` | codex | done | [PR #35](https://github.com/houyi-Tang/voicelex/pull/35) |
| 37 | App Store preparation (approved app icon, screenshots of shipping UI, privacy policy and disclosure worksheet, release blockers) | `codex/app-store-preparation` | codex | in-progress | — |
| 38 | Automatic AI rescue is cancelled mid-request (`NSURLErrorDomain -999`) when the next utterance restarts recognition, then misreported as "provider rejected"; manual Ask AI is unaffected | `claude/phase0-ai-auto-cancel` | claude | done | [PR #37](https://github.com/houyi-Tang/voicelex/pull/37) |
| 39 | Dictionary glosses sometimes display Traditional Chinese; normalize displayed Chinese glosses to Simplified | `claude/phase0-simplified-glosses` | claude | done | [PR #38](https://github.com/houyi-Tang/voicelex/pull/38) |
| 40 | Remove the two `nonisolated(unsafe)`-is-unnecessary Swift 6 warnings in `SystemAudioEngine`/`SystemAudioSession` | `claude/phase0-warning-cleanup` | claude | done | [PR #39](https://github.com/houyi-Tang/voicelex/pull/39) |
| 41 | App Store Connect metadata draft (names, subtitles, descriptions, keywords, review notes, export compliance, China-mainland and dictionary-license notes) | `claude/app-store-metadata` | claude | done | [PR #40](https://github.com/houyi-Tang/voicelex/pull/40) |

Task definitions and acceptance criteria: see `docs/VoiceLex_PRD.md` §19 (task list) and §14 (phase exit criteria).

## Notes for Task 36 (Ordinary lookup stalls)

On 2026-11-24, the iOS 27.2.1 device logged VAD speech end and a restarted SpeechAnalyzer stream without a corresponding final transcript. Ordinary lookup stayed in `.processing`, which prevented subsequent voiced input from starting a fresh lookup. Keep the old result stream active for up to 750 ms after finalization and return to listening if no final result reaches the coordinator. Simulator tests verify a late final and recovery without a final. Recheck continuous local lookups in Task 34.

## Notes for Task 35 (Startup permission crash)

On 2026-11-24, Phase 0 device sign-off hit a repeatable crash after tapping Start on iPhone 16 Pro / iOS 27.2.1. Speech assets were ready. Three device crash reports showed `EXC_BREAKPOINT`: the system speech authorization callback ran off-main and entered a closure isolated to the main actor. The fix sends both permission callbacks through a nonisolated adapter with explicit `@Sendable` completions. Retest an existing grant and a new permission prompt before completing Task 34.

## Notes for whoever picks up Task 5 (Camera OCR)

- ~~Merge PR #5 (Task 7) first.~~ Done — `VoiceLexCore` is linked into the App target on `main`. If PR #6 (Task 5) was branched before this landed, rebase onto current `main` before merging to avoid redoing the package link or hitting a pbxproj conflict.
- **Architecture split** (see `CLAUDE.md` → Architecture Rules #7): `TextRecognizing` protocol + Vision-backed service + Mock → App target `Infrastructure/OCR/` (touches Vision.framework). `PageContext`/`OCRLine`/`PageToken` models + tokenization/hyphenation-merge logic → `VoiceLexCore` (pure Swift, testable via `swift test`).
- **Privacy red line (non-negotiable, see `CLAUDE.md`):** raw photos are NOT persisted by default — only the extracted `PageContext` (text + word positions) is kept. Don't write the captured image to disk, Photos library, or any cache beyond transient in-memory OCR processing.
- **Camera Info.plist key needed:** `NSCameraUsageDescription`, a specific purpose string (not generic "for a better experience"). Like the mic/speech keys in Task 1, this is a manual Xcode UI step (pbxproj-touching) — flag it, don't try to script it.
- **Scope: static single photo only.** PRD explicitly excludes continuous/live camera scanning for v1 (that's Phase 2 territory) — Task 5 is just "take one photo → run OCR → build a PageContext," not a live scanner.
- **Camera doesn't work in Simulator either** — same Protocol+Mock-first, real-device-test-last pattern as Task 1.
- **Follow-up after Task 5 lands:** tracked as Task 9 above.

## Notes for Task 10 (Multi-provider AI BYOK)

- **Dependency:** start only after Task 6 / PR #9 is merged. Keep Task 6's reviewed OpenAI path working while adding providers.
- **Beginner-first setup:** the normal flow is a provider picker followed by one secure API-key field and a Test Connection action. Do not require users to know endpoint URLs, protocol names, or model IDs.
- **No automatic key probing:** provider keys can share formats. Never send one credential to multiple companies to guess where it belongs.
- **Provider choices:** OpenAI, DeepSeek, Qwen/Bailian, and Kimi are first-class presets. Put base URL and model controls behind a separate Custom OpenAI-compatible option.
- **Adapter split:** keep OpenAI's Responses API adapter; add one reusable OpenAI-compatible Chat Completions adapter driven by provider profiles. Do not duplicate the full networking stack per provider.
- **Credentials:** store one Keychain item per provider. Switching providers must not reveal, copy, or overwrite another provider's key.
- **Capability gating:** provider profiles declare supported input/output capabilities. Task 10 is text-only; audio and image uploads remain unsupported even if a selected model is multimodal.
- **Minimum upload:** word rescue sends transcript + local candidates; optional context sends at most the one sentence around the target word. Never send `PageContext.uniqueWords` for the full page, a page photo, raw audio, or lookup history.
- **Local fallback:** no key, invalid key, quota errors, unsupported model behavior, and network failures must all preserve local candidate lookup.
- **Tests:** provider profile routing, key isolation, compatible JSON parsing/allowlist validation, no-key path, network failure, duplicate suppression, context minimization, and proof that audio/image payloads cannot be constructed.

## Notes for Task 13 (Adaptive VAD end-of-speech detection)

Found live, on-device, right after Task 12 / PR #12 landed (which correctly fixed VAD's Int16 format-blindness — that fix is solid and not in question here). Real device data (iPhone 16 Pro, iOS 26.5.2), captured via temporary diagnostic logging since reverted:
- Ambient/quiet room noise floor: ~0.0003–0.0007 RMS (normalized, on the post-`AudioCaptureService`-conversion buffer VAD actually receives).
- One "speaking at a normal, non-shouting volume" sample: ~0.0068 RMS.
- The original `silenceEnergyThreshold: 0.02` required near-shouting to ever cross it.
- Lowering it to `0.005` made normal speech trigger `.speechStarted`, but then utterances never ended at the right time — room noise apparently sits close enough to that threshold that `silentMilliseconds` in `processWhileSpeaking` never accumulates a full `endSilenceMilliseconds` (750ms) of *continuous* sub-threshold audio.
- **Current interim state:** `silenceEnergyThreshold` is set to `0.01` as a stopgap so testing isn't fully blocked. This is not a real fix — replace/remove it as part of this task.

**Root problem:** a single fixed absolute threshold can't simultaneously (a) reject a given room's noise floor and (b) reliably catch normal conversational speech, especially softer trailing syllables — the two requirements pull in opposite directions and the right constant varies by device/environment/mic distance.

**Requested design direction** (evaluate and adjust as you see fit — this is the shape of the fix, not a mandate):
- Track a short rolling measure of "recent voiced energy" while `isSpeaking == true` (e.g. an exponential moving average, or peak-over-last-N-buffers).
- Treat a sudden, sustained *relative* drop (e.g. current energy falls below some fraction — 30–40%? — of that rolling reference) as the real end-of-speech signal, rather than relying solely on `endSilenceMilliseconds` of purely sub-absolute-threshold audio.
- The absolute `silenceEnergyThreshold` likely still has a role for *onset* detection and as a hard floor so the relative-drop logic never fires from pure silence. Keep `minimumUtteranceMilliseconds`/`speechStartMilliseconds`/`maximumUtteranceMilliseconds` semantics as-is — this is specifically about "is the user still talking" once speech has started.
- Consider whether the same rolling/adaptive approach should help *onset* too (e.g. calibrate against a brief leading silence sample), so quiet and noisy rooms don't need different hardcoded constants at all. Even just fixing the offset/end-of-speech side unblocks real usage.
- Update/extend `VoiceActivityDetectorTests.swift` accordingly — e.g. a sequence that starts loud, stays loud, then drops to a level still above some naive absolute floor but should now correctly end the utterance because it's a large relative drop from the recent peak.

## Notes for Task 14 (Proactive speech-model installation)

- **Feasibility check first:** `AssetInventory`/`SpeechTranscriber` (iOS 26) almost certainly cannot be literally bundled into the app's `.ipa` — these read as Apple-managed shared system assets (similar to Siri/Dictation models), not app-bundleable resources. Verify against the actual SDK before assuming either way; don't guess.
- **Likely real fix:** trigger `SpeechAssetInventoryManager.ensureAssets` proactively at app launch (or first onboarding screen) instead of lazily inside `beginUtteranceRecognition()` on the user's first Start tap, so installation has already completed (or is progressing) by the time they actually want to listen. Show a one-time "Preparing speech recognition…" state if installation is still in flight when Start is tapped.
- Depends on Task 13 landing cleanly first isn't required, but touches the same `AppleSpeechAnalyzerService`/`SpeechAssetInventoryManager` area from Task 11 — coordinate branch base accordingly.

## Notes for Task 15 (UI localization)

- Minimum: English + Simplified Chinese, user-selectable (not just following system locale, though following system locale as the default is fine).
- This changes CLAUDE.md's Coding Conventions rule ("User-visible strings in English; keep them short") — update that rule as part of this task once the approach is decided (String Catalog vs. manual `Localizable.strings`, and how selection is exposed in Settings).
- Keep the "short, arm's-length-readable" sizing constraint (word 32–44pt, gloss 24–30pt) — this is about language, not layout.

## Notes for Task 16 (Voice-driven candidate selection)

- While `.ambiguous(candidates)` is showing, a new recognized utterance should be checked for an ordinal/selection intent ("the first one", "第一个", "second", "第二个", etc.) before being treated as a fresh word lookup — route a match to the existing `selectCandidate(_:)` path.
- Natural home for the parsing logic is `CommandParser`/a sibling type in `VoiceLexCore` (pure Swift, no framework dependency) per Architecture Rule 7 — keep `ReadingSessionViewModel` as the wiring/state layer only.
- Needs a clear fallback: an utterance that doesn't match any ordinal pattern while `.ambiguous` is showing should presumably still be treated as a normal new lookup (don't strand the user).

## Notes for Task 17 (Multi-sense Chinese-first definitions)

- `DictionaryEntry.senses` is already `[DictionarySense]` (an array) and `DictionarySense` already has `chineseGloss` — the data model does not need to change.
- Two real gaps: (1) `ReadingSessionView.resolvedView` only reads `entry.senses.first` — needs to iterate and render multiple senses (top few, per PRD "常用释义"). (2) `StubDictionaryData`'s `entry(...)` helper hardcodes exactly one `DictionarySense` per word — enrich at least the words likely to be tested with 2–3 senses each.
- "释义都要是中文" — decide whether to drop the English gloss from the resolved view entirely or de-emphasize it; either way Chinese should be the primary/first-shown text per sense.
- Full multi-sense coverage across the whole vocabulary is ultimately blocked on the real dictionary swap-in (PRD §6.7.1, explicitly out of scope for the hand-authored stub) — this task is about fixing the model→UI wiring and proving it out on a representative subset of the stub data, not authoring a complete dictionary.

## Notes for Task 18 (Real offline dictionary)

- **License and provenance first:** audit the actual dictionary data, not only the repository's code license. ECDICT is a practical candidate because it contains English/Chinese definitions, phonetics, forms, and frequency metadata and publishes CSV/SQLite tooling, but its assembled source provenance still needs a documented redistribution review before bundling. Do not scrape or bundle commercial dictionary text.
- **No runtime CSV/JSON load:** add a deterministic build-time importer that normalizes the approved source into a compact, read-only SQLite database shipped in the App bundle. Suggested tables/indexes: entries/headwords, ordered senses, normalized forms, and indexed prefix/frequency fields.
- **Architecture boundary:** the `SQLite3`-importing `DictionaryProviding` conformance belongs in the App target under `Infrastructure/Dictionary/`; reusable normalization/schema mapping that does not import system frameworks can remain in `VoiceLexCore`. Prefer system SQLite3; adding GRDB or any other dependency requires explicit approval.
- **Default wiring:** replace `ReadingSessionViewModel`'s production default `StubDictionaryProvider` with the bundled SQLite provider. Unit tests should continue injecting the stub. A missing, corrupt, or schema-incompatible bundle must produce a typed recoverable error, never silently masquerade as the 112-word test dictionary.
- **Multi-sense UI follow-up:** real entries commonly have more than Task 17's three visible senses, so provide a clear "+N more" or expandable/scrollable affordance and make sense separators adapt beyond iPhone portrait width.
- **Coverage:** exact/case-insensitive lookup, inflected and irregular forms, ordered multi-sense mapping, prefix search, frequency ranks, corrupt/missing database handling, attribution/license metadata, and large-dataset startup/query/memory measurements on simulator and device.

## Notes for Task 19 (Ambiguous/resolved-state settle period + voice quit commands)

Found live, on-device, 2026-07-20. Confirmed via code that `accept()` correctly sets `.resolved` when a spoken selection command matches, and the unmatched/out-of-range paths already behave as designed (Task 16). The reported symptom — saying "the first one" appears to work, then the app seems to immediately jump back into listening before the user can read anything — is best explained by `handleCaptured`'s existing behavior of flipping `state` to `.hearing` the instant VAD detects *any* new voiced buffer while `.resolved`/`.ambiguous` is showing (continuous-listening is intentional per the PRD, but there's currently no grace period). Now that Task 13 lowered the onset threshold for normal-volume speech to work at all, incidental sound (breathing, movement, ambient noise) crosses that threshold far more easily than before, so the resolved/ambiguous screen can be interrupted within a second or two of appearing.

- **Settle period:** while `.ambiguous`/`.resolved` is showing, don't let a new VAD `.speechStarted` immediately flip `state` to `.hearing`/interrupt the display. Two exits, as requested: (1) an explicit spoken command (selection ordinal for `.ambiguous`, or a new quit/cancel lexicon — see below), or (2) an idle timeout (~10s) that auto-resumes free listening if the user doesn't act.
- **Voice quit/cancel commands:** add English (`"stop"`, `"cancel"`, `"never mind"`, `"next"`) and Chinese (`"取消"`, `"下一个"`, `"算了"`) commands that exit `.ambiguous`/`.resolved` back to `.listening` immediately, independent of the timeout. Natural home is alongside `CandidateSelectionParser` in `VoiceLexCore` (a sibling parser, or an extended result type covering select/quit/no-match) per Architecture Rule 7.
- **Ordinal grammar coverage double-check:** bare ordinals ("first", "second") and mixed English/Chinese phrasing were already in scope for Task 16 and the existing `CandidateSelectionParserTests` cover them — re-verify on device specifically (the user's device test suggested they weren't working, but this may be the settle-period problem above masking a parser that's actually fine, not a parser gap. Confirm which before changing the parser itself).
- This interacts with Task 13's threshold tuning — don't over-correct by raising the onset threshold back up as a workaround; the settle period should be the fix, keeping normal-volume speech detection intact.

## Notes for Task 20 (AI request diagnostics + real-failure investigation)

Found live, on-device, 2026-07-20 with real OpenAI and DeepSeek API keys, both passing Test Connection but failing on actual `Ask AI` with the generic "服务商拒绝了请求" (`AIServiceError.providerRejected`) message, and the in-flight spinner silently reverting to `.ambiguous` on failure (working as designed for the fallback, but the failure itself is undiagnosable from current data).

- **Root problem: `VoiceLex/Infrastructure/AI/*.swift` and `Infrastructure/Networking/URLSessionHTTPClient.swift` contain zero `AppLogger` calls.** Every non-2xx/401/403/402/429 HTTP status from either `OpenAIProvider.validateStatus` or `OpenAICompatibleChatProvider.validateStatus` — and every non-timeout, non-connectivity `URLError` from `URLSessionHTTPClient.send` — is silently collapsed into `.providerRejected` with the real status code, response body, and underlying error discarded. This is the first thing to fix: log (at `.error` level, via `AppLogger`) the HTTP status code and a truncated response body preview on every `validateStatus` failure and every unexpected `URLError`, with the `Authorization` header/API key never logged. Without this, the failure cannot be diagnosed further — this must land and be re-tested before investigating root cause further.
- **What's already ruled out:** `deepseek-v4-flash` (the DeepSeek preset model ID) was independently verified via live web search on 2026-07-20 to be DeepSeek's current primary model name (replacing the `deepseek-chat`/`deepseek-reasoner` aliases being deprecated the same week) — so it is very unlikely to be a wrong-model-name 404 for DeepSeek specifically. Both providers use structurally different request paths (OpenAI: native Responses API with `text.format.json_schema`; DeepSeek: the shared `OpenAICompatibleChatProvider`'s Chat Completions path with `response_format: json_object`) yet both fail the same way — worth checking for a cause common to both rather than assuming two independent provider-specific bugs.
- **Worth checking once logging lands:** (1) whether `AIConfiguration.default.model = "gpt-5-mini"` is a currently valid OpenAI model ID — web search on 2026-07-20 found OpenAI's current flagship naming has moved to point-release names (GPT-5.4 mini, GPT-5.5, GPT-5.6 Sol/Terra/Luna) and did not clearly confirm a bare "gpt-5-mini" as still live, though a docs page for it exists — don't assume either way, check the real HTTP status/body once available; (2) whether the OpenAI Responses API's `strict: true` structured-output schema (`text.format.json_schema`) has a validation requirement not currently met (both `wordResolutionSchema` and `contextExplanationSchema` in `OpenAIProvider.swift` look compliant with what's documented — `additionalProperties: false`, all properties in `required`, nullable-as-`["type", "null"]` — but this needs verification against a live 400 response body, not guessing); (3) whether `AIRescueService`'s daily-limit/cooldown bookkeeping could be swallowing an early attempt and returning a stale cached failure — check the actual call count logged once step 1 lands.
- **Test coverage:** once the real cause is found, add a regression test reproducing it (a `MockHTTPClient` response shaped like whatever the real failure turns out to be), not just a log-line addition.
- **Status (2026-07-21):** logging landed in [PR #20](https://github.com/houyi-Tang/voicelex/pull/20) — `AppLogger.ai` now logs status code + truncated body preview at every previously-silent `validateStatus`/`URLError` rejection point. Awaiting on-device re-test of a real `Ask AI` failure to read the actual cause from Console.app before any further fix.

## Notes for Task 21 (Settings screen fixes: language propagation + daily limit input)

**Language picker confirmed broken on device (2026-07-20), not just an unverified gap.** After selecting 简体中文 in `AISettingsView`'s picker, the Settings screen stays entirely in English — navigation title, every `Section` header, every `Toggle` label, etc. This is stronger than the P3 flagged in the Task 15 / PR #15 review (which only worried about a partial/subtle gap); it looks like the picker selection isn't propagating to the screen's own rendering at all.

**Where to look first — a concrete, code-grounded hypothesis, not a guess to implement blindly:**
- `VoiceLexApp.body` applies `.environment(\.locale, appLanguage.locale)` to the root `NavigationStack` *before* both `.sheet(...)` calls in the modifier chain, which is the correct order for a sheet to inherit an environment override — so this isn't a simple chain-ordering bug.
- `AISettingsView` declares its **own separate** `@AppStorage(AppLanguage.storageKey) private var selectedLanguage = AppLanguage.system.rawValue` (used only to drive the `Picker`'s `selection:`), distinct from the `@AppStorage` of the same key that `VoiceLexApp` reads to compute `appLanguage` for the `.environment()` override. Both are supposed to observe the same UserDefaults key and invalidate independently — that's the standard `@AppStorage` cross-view pattern — but empirically the Settings screen isn't picking up the change while already presented as a sheet.
- Things to verify rather than assume: (1) does `VoiceLexApp`'s `Scene`/`WindowGroup` body actually re-evaluate promptly when `@AppStorage` changes from within an already-presented sheet, the same way a plain `View` hierarchy would? (2) does the implicit `Text("key")`/`Section("key")`/`Toggle("key", ...)` `LocalizedStringKey` path actually resolve against `Environment(\.locale)` on this SDK, or does something about this project's setup (e.g. the custom `AppLocalization` bundle-lookup helper existing at all suggests a prior discovery that plain environment-locale `Text` resolution wasn't reliable) make it not react? (3) as a defensive fix regardless of root cause, consider applying `.environment(\.locale, appLanguage.locale)` directly on the sheet's own content (`AISettingsView()`) rather than relying solely on inheritance from the Scene root, and/or having `AISettingsView` read the language selection the same way `VoiceLexApp` does instead of maintaining a parallel `@AppStorage` binding.
- Confirm the explicit `AppLocalization.string(locale:)` call sites in the same screen (e.g. the Test Connection status message) have the identical problem or not — that tells you whether the environment itself is stale for the whole view, or only the implicit-key resolution path is broken.

**Daily request limit control:** `Stepper(value: $dailyRequestLimit, in: 1...50)` only offers +/- one at a time. Add a way to type the number directly (e.g. a `TextField` with a numeric keyboard bound to the same `@AppStorage` value, clamped to `1...50`, alongside or instead of the stepper) so a user doesn't have to tap fifty times to reach the top of the range.

## Notes for Task 22 (Definition display options)

- **Toggle to hide English gloss:** add a Settings toggle (persisted via `@AppStorage`, alongside the existing AI Rescue toggles) that, when on, hides `sense.englishGloss` entirely in `ResolvedDefinitionView` and raises `maximumVisibleSenses` (currently a hardcoded `3`) so more Chinese senses show in the reclaimed space instead.
- **Separate, harder problem — translating the English gloss itself:** the user's "Iran" example showed the Chinese gloss is just the head translation ("伊朗") while the fuller descriptive definition ("a country in the Middle East whose capital is Tehran...") only exists in `englishGloss`, sourced directly from FreeDict's English definition text with no independent Chinese equivalent. Hiding English doesn't recover this information — it's simply not present in Chinese in the source data. Don't conflate this with the toggle above. If addressed at all, this needs either a licensed/curated Chinese definition source (import-time, same rigor as Task 18's audit) or on-demand AI translation (which would need to be opt-in given the privacy/cost implications already established for `AIRescueService`) — treat as a separate decision, not a quick fix.

## Notes for Task 23 (Common-sense-first ordering)

FreeDict senses import in TEI source order (`docs/DictionaryDataAudit.md`: "Top-level translated senses become ordered `DictionarySense` rows" — no frequency/commonness weighting). Confirmed via the bundled database: `Set` → first sense is the proper-noun "赛特 (Egyptian god)" reading, not the common verb/noun senses. FreeDict has no frequency field at the sense level (only `entries.frequency_rank`, currently always null per Task 18's audit — an entry-level rank wouldn't fix sense-level ordering within one entry anyway). Options to evaluate: (1) a cheap heuristic — deprioritize senses whose `part_of_speech` is a proper-noun-like tag relative to common parts of speech; (2) hand-curate ordering overrides for a short list of headwords where the default source order is obviously wrong (similar in spirit to Task 17's hand-enrichment of 8 representative stub words, but for reordering rather than adding); (3) source a frequency-annotated sense dataset and do a proper weighted sort, which is a much bigger lift. Don't silently drop or hide the "wrong-order" senses — PRD's multi-sense requirement still applies, this is about ordering, not filtering.

## Notes for Task 24 (Settle-period deadlock + VAD end-of-speech over-triggering)

Found live, on-device, 2026-07-22, testing Task 19/21 right after merge. Two independent bugs, both real, both reproduced with Xcode console attached:

**Bug A — settle period from Task 19 (PR #19) deadlocks instead of protecting.** The user's actual intent for the 10s settle period (clarified after this device pass) was narrower than what got built: it should only protect `.ambiguous` (candidates showing, so "the first one" isn't clipped by continuous listening flipping state to `.hearing` mid-utterance) — **not** `.resolved` (a definition is already showing; the app's core promise is continuous lookup while reading, so a fresh word should be looked up immediately, not held behind a 10s lock). The shipped implementation protects both identically via `isProtectedDisplay(_:)` (`ReadingSessionViewModel.swift`), which is already wrong on its own, but there's a second, worse bug on top: in `handleRecognition(result:)`,
```swift
if isSettledDisplayCommand {
    scheduleDisplaySettlePeriod()
    return
}
```
any *recognized, non-command* utterance during the settle period **re-arms the 10s timer and is discarded** rather than either (a) being treated as a new lookup, or (b) at least leaving the existing timer alone. If the user keeps speaking (e.g. reading further down the page) each utterance resets the countdown, so the settle period never actually expires and the display never leaves `.resolved`/`.ambiguous` — this is a livelock, not a 10-second delay. Device symptom: said several words in a row after one resolved, each appeared correctly in `finalTranscripts`/history (proving recognition itself worked), but the definition on screen never changed and the app never returned to free listening on its own.

**Bug B — VAD end-of-speech threshold over-triggers in moderate ambient noise, discarding whole words.** `VoiceActivityConfiguration.auto.endSpeechEnergyDropRatio` is `0.35` (`Shared/Configuration/VoiceActivityConfiguration.swift`). Real device log captured while reproducing Bug A (ambient noise higher than the quieter room Task 13 was originally tuned/verified in):
- `ambient 0.002262`, `speech reference 0.016628` → computed end threshold = `0.002262 + (0.016628 − 0.002262) × 0.35 ≈ 0.00729`.
- Mid-word RMS dips (natural pauses between syllables / soft consonants) measured at `0.002526` and `0.002307` — both below that `0.00729` line — get read as "speech ended".
- The resulting fragment is shorter than `minimumUtteranceMilliseconds` (250ms), so it's discarded via `.speechDiscarded` rather than finalized. Console showed dozens of these (`restart #39`, `restart #40`, ...) for a single word like "terrible" that never finalized — the user experienced this as "keeps listening, never gives a definition."
- This is the same tension Task 13's original notes already flagged (a single ratio can't simultaneously reject a noisy room's mid-word dips and still catch real end-of-speech promptly) — it just wasn't caught at the review room's ambient level. Try lowering `endSpeechEnergyDropRatio` toward `~0.15–0.2` and re-verify on device across both a quiet and a moderately noisy room that (a) mid-word dips no longer trigger `.speechDiscarded`, and (b) real end-of-speech is still detected promptly (no regression toward Task 13's original "never ends" failure mode). This may need to stay a tunable rather than a single perfect constant — check whether an even more adaptive approach (e.g. also widening the *minimum* fragment duration counted toward `.speechDiscarded`, or requiring the drop to *sustain* for some minimum silence duration before counting, similar in spirit to `endSilenceMilliseconds`) is warranted instead of just moving the ratio.

**What's ruled out — do not re-investigate:** a suspected memory leak (every utterance builds a fresh `SpeechAnalyzer`/`SpeechTranscriber` with `modelRetention: .lingering` in `AppleSpeechAnalyzerService.prepare()`) was hypothesized after an earlier session crash (Xcode: "Debug session ended with code 9: Terminated due to memory issue"). Measured directly on-device via Xcode's Debug navigator: 40 analyzer instances created (`SpeechAnalyzer #40` in the log) moved memory from a 20.2 MB baseline to only 25.2 MB — not a leak. The earlier OOM kill is real but unexplained and NOT reproduced by anything in this task; don't fold it into this fix, and don't spend time on `.lingering`/analyzer-lifecycle changes as part of Bug A/B — if the OOM recurs, it needs its own separate repro and investigation.

**Fix direction (align on this, don't just shorten the 10s number):**
- Split `.ambiguous` and `.resolved` protection instead of treating them identically under one `isProtectedDisplay(_:)`. `.ambiguous` keeps a bounded settle window so a selection command isn't clipped. `.resolved` should not block a new recognized utterance from starting a fresh lookup at all.
- Whatever settle behavior remains for `.ambiguous` must not let ordinary (non-command) speech re-arm the timer indefinitely — either let it fall through to a normal lookup, or explicitly cap total protected time regardless of further speech, so it can never livelock.
- Existing Task 19 tests (`ReadingSessionViewModelTests` — `testSettledDisplayTimesOutToFreeListening`, `testSpeakingPausesSettledDisplayTimeout`, etc.) encode the old shared-protection semantics and will need updating to match the new split behavior, not just left passing incidentally.
- For Bug B, update/extend `VoiceActivityDetectorTests` with a case modeling this exact scenario (moderate ambient floor, a mid-word dip that shouldn't count as end-of-speech) in addition to re-tuning the constant.

## Notes for Task 25 (Daily request limit number-pad dismissal)

- Confirmed on a physical iPhone running iOS 26: the `TextField(value:format:)` daily-limit editor uses `.numberPad`, but the shared SwiftUI `ToolbarItemGroup(placement: .keyboard)` is not rendered for that keyboard session. The same toolbar appears for the screen's String-bound default-keyboard fields.
- The fix must provide an obvious Done action that dismisses this numeric keyboard on a real device. Prefer a narrowly scoped UIKit-backed field with an explicit `inputAccessoryView` if SwiftUI cannot attach the toolbar reliably; do not weaken numeric validation or the existing `1...50` clamp.
- Preserve the Stepper and shared daily-limit binding behavior. Do not touch project files or add dependencies.
- This behavior cannot be signed off in the simulator. Add host-testable coverage where useful, but include a numbered physical-device verification checklist in the PR.

## Notes for Task 26 (Dictionary source replacement evaluation)

- **Evaluate before replacing:** the bundled FreeDict `eng-zho` source has clear
  Chinese-gloss and sense-order quality problems, but a replacement must improve
  real reading lookups without weakening offline operation, reproducibility, or
  redistribution safety.
- **Candidates:** compare the pinned bundled FreeDict release with English
  entries filtered from Kaikki's machine-readable Chinese Wiktionary
  extraction, which provides Chinese-language glosses. ECDICT may be used only
  as an internal quality reference because its repository-level MIT license
  does not establish provenance for every assembled definition; do not commit
  or bundle ECDICT data.
- **Representative benchmark:** pin a review set of 100–200 words covering
  common polysemy, proper-noun/common-word collisions, inflections, ordinary
  fiction/nonfiction vocabulary, and missing/poor Chinese glosses observed
  during device testing. Keep expected review judgments human-readable and
  source-independent.
- **Reproducible tooling:** use standard-library-only build-time scripts to
  normalize candidate exports and report coverage, usable Chinese gloss
  availability, first-sense suitability, and bundle-size estimates. Pin source
  URLs, versions/dates, checksums, and licenses. Do not add a runtime dependency.
- **Decision gate:** document a clear replace/retain result. If a candidate
  passes both quality and redistribution gates, create a separate implementation
  task for the actual importer/database migration so this evaluation PR does not
  silently swap production data.

## Notes for Task 27 (Unbounded finalTranscripts + unexplained OOM)

Found during the post-Task-26 full-code review (2026-07-26), by static inspection, not by a crash repro.

- **Confirmed defect:** `ReadingSessionViewModel.finalTranscripts` is appended on every recognized utterance (`handleRecognition`) and **never trimmed or cleared anywhere in the app's lifetime**. `stopSession()` deliberately resets `recentResolvedWords` and `partialTranscript` but omits this array, so history survives Stop/Start cycles and grows for as long as the process lives. Compare with the two neighbouring buffers, which *are* bounded: `recentResolvedWords` is capped at 5 entries, and `PreRollAudioBuffer` is bounded by `maximumMilliseconds`. This one is the outlier.
- **Deciding the fix is a product call, not a mechanical one** — do not just add a cap without deciding the intent: (a) should history reset on `stopSession()` (treating a session as the unit), or (b) persist across sessions but capped at N entries, or (c) stay unbounded because the user wants a full reading log? The current behavior looks like an oversight rather than any of these decided deliberately. Whichever is chosen, `ReadingSessionView`'s history `List` already keys on `\.offset`, so trimming won't break identity.
- **Related but NOT proven to be the same bug — the unexplained OOM:** on 2026-07-22 a device session died with Xcode reporting `Debug session ended with code 9: Terminated due to memory issue`. A suspected `SpeechAnalyzer`/`SpeechTranscriber` leak (each utterance builds a fresh one with `modelRetention: .lingering` in `AppleSpeechAnalyzerService.prepare()`) was **ruled out by direct on-device measurement**: 40 analyzer instances moved memory only from a 20.2 MB baseline to 25.2 MB. Do not re-investigate `.lingering`/analyzer lifecycle on that hypothesis. `finalTranscripts` is a plausible contributor for a *long* session but the strings are small, so it is unlikely to be a full explanation on its own either — treat the OOM as still-unexplained and needing its own repro (long soak, Instruments Allocations/Leaks) rather than assuming this array is the cause.
- **Task 27 decision:** preserve the visible transcript history across Stop/Start because
  the control represents Pause/Resume during one reading flow, but cap it at the
  newest 100 finalized utterances via `ReadingSessionConfiguration`. This fixes the
  confirmed unbounded-growth defect without presenting the change as an explanation
  for the one-off OOM; that still requires a long device soak with Instruments.

## Notes for Task 28 (Adopt Swift 6 language mode for the App target)

Found during the post-Task-26 full-code review (2026-07-26).

`CLAUDE.md`'s Tech Stack says "Swift 6", and `VoiceLexCore/Package.swift` genuinely is (`swift-tools-version: 6.0`). But the **App target and test target are built with `SWIFT_VERSION = 5.0` and no `SWIFT_STRICT_CONCURRENCY` setting**, so Swift 6's data-race diagnostics are not actually enforced on exactly the code that needs them most (audio/speech actors, several generation-token races that PRs #5/#7/#11/#14 were all fixing by hand).

Measured, not assumed — compiling the App target with `SWIFT_VERSION=6.0` currently produces:
- **15 errors** in `AppError.swift`, all from `nonisolated` `LocalizedError` conformance calling MainActor-isolated `AppLocalization`. **Already fixed on `main`** (commit "Mark AppLocalization and AppLogger nonisolated") — `AppLocalization` and `AppLogger` are stateless and are now explicitly `nonisolated`, which also fixed a latent same-class issue where `AppLogger`'s `nonisolated` loggers took MainActor-isolated default values.
- **2 remaining errors**, both `pattern that the region-based isolation checker does not understand how to check. Please file a bug` at `AppleSpeechAnalyzerService.append(_:)` and `MockSpeechRecognizer.append(_:)`. These are a **compiler limitation** around passing the non-`Sendable` `AVAudioPCMBuffer` across an actor boundary, not an obvious defect in our code. This is what makes the task non-trivial: resolving them likely means changing how audio buffers cross into the recognizer actor (e.g. copying into a `Sendable` value type, or restructuring the protocol), which touches the audio hot path and needs device verification for latency/dropouts.
- Note the project also sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, which is what silently bound the stateless helpers above to MainActor in the first place. Audit for other stateless types that should be `nonisolated` as part of this work.

Suggested order: flip the setting, fix or explicitly justify the 2 buffer-crossing errors, then re-run the full suite plus a device pass focused on audio latency and the restart loop.

**Task 28 implementation decision:** keep the `SpeechRecognizing` protocol
signature unchanged. Use a narrowly scoped, zero-copy audio ownership-transfer
box for the compiler's `AVAudioPCMBuffer` region-isolation limitation; make the
real and mock `append(_:)` witnesses nonisolated, and audit stateless/value
helpers that were unintentionally MainActor-bound. Because repository rules
forbid direct `.pbxproj` edits, setting VoiceLex and VoiceLexTests to Swift 6
for Debug and Release remains a documented Xcode UI step after merge.

## Notes for Task 29 (Ask AI silently discarded by the settle-period race)

**This is the real root cause of "AI 不工作", found 2026-07-26. It is NOT a provider rejection.**

`ReadingSessionViewModel.askAI()` captures `aiRequestGeneration` before awaiting, then re-checks it after:

```swift
let response = try await aiRescueService.resolveWord(pendingAIRequest)
guard aiRequestGeneration == requestGeneration,
      self.pendingAIRequest == pendingAIRequest else {
    return          // silent: no state change, no aiStatusError, no log
}
```

`displaySettlePeriodExpired()` (the 10s `.ambiguous` timer from Task 19/24) calls `clearPendingAIRescue()`, which does `aiRequestGeneration += 1` **and** `pendingAIRequest = nil`, and then sets `state = .listening`. Timeline:

| t | event |
|---|---|
| 0s | candidates appear → `scheduleDisplaySettlePeriod()` starts the 10s timer |
| ~2–3s | user taps Ask AI → request in flight, spinner shows |
| **10s** | settle expires → `clearPendingAIRescue()` → generation bumped, request nil, `state = .listening` |
| ~11s+ | AI response arrives (**possibly a perfectly good 200 OK**) → guard fails → silent `return` |

Observable result, exactly matching the device report: spinner spins, then disappears, **no definition, no error text, and the candidate list is gone**.

**Why "no error message" is strong evidence for this specific path.** `aiStatusError` *is* rendered (`ReadingSessionView.swift`, the `if let error = viewModel.aiStatusError` block under the Ask AI button), so any thrown error would be visible. The silent `return` above is the only path in `askAI()` that ends the spinner without setting `aiStatusError`. Additionally, once `state` becomes `.listening` the entire ambiguous UI — including that error text — is removed, so even a set error would be invisible. Both readings converge on the settle timer firing mid-request.

**Note on the earlier diagnosis, so it is not repeated:** a console filter for `rejected` returned "No Matches", which was briefly read as proof that the HTTP request succeeded. **That evidence is invalid** — the search was run in a stale Xcode window (`claude/phase0-retrospective-fixes`, destination "My Mac") that had no debug session attached. Whether the underlying HTTP call succeeds or fails is therefore still unconfirmed. Re-run the filter in the window that is actually running on device before drawing any conclusion about provider behavior. The settle-period race is a defect in its own right regardless of what the HTTP layer returns.

**Fix direction (align before implementing):**
- An in-flight AI request must not be cancelled by a display timer. Either pause/suspend the settle timer for the duration of the request, or keep the request's own lifetime independent of the display state and re-present the result when it arrives.
- The silent `return` should never be fully silent: if a result really must be discarded, that decision deserves a log line at minimum, and the user needs *some* feedback rather than a spinner that vanishes.
- Consider whether `clearPendingAIRescue()` conflating three concerns (generation token, pending request, UI affordance flags) is what makes this class of bug easy to introduce.

**Task 29 implementation decision:** the display settle timer is suspended for the
entire lifetime of an AI request, including any attempted rearm from concurrent VAD
events. A failed current request keeps its local candidates and visible error, then
starts a fresh settle period; responses made stale by an explicit user action are
discarded with an `AppLogger.ai` reason and cannot overwrite the newer state.

## Notes for Task 30 (Refresh provider model IDs and add a staleness guard)

Verified via live web search on 2026-07-26. Current code values vs. reality:

| Provider | Code value | Status | Notes |
|---|---|---|---|
| OpenAI | `gpt-5-mini` | **Retired / does not exist** | The GPT-5 series has been retired. Current: `gpt-5.6-sol` / `gpt-5.6-terra` / `gpt-5.6-luna` (bare `gpt-5.6` aliases to Sol; GA 2026-07-09), plus `gpt-5.5` and `gpt-5.4-mini`. For VoiceLex's short structured-JSON word resolution, `gpt-5.6-luna` (cheapest/fastest tier) or `gpt-5.4-mini` fit the workload. |
| DeepSeek | `deepseek-v4-flash` | **Valid** | Confirmed current; `deepseek-v4-pro` is the larger sibling. Legacy `deepseek-chat`/`deepseek-reasoner` aliases were deprecated 2026-07-24. |
| Qwen | `qwen-plus` | **Valid** | Still served (dated snapshots exist); `qwen3-max` is the newer flagship. |
| Kimi | `kimi-k2.6` | **Likely valid but no longer newest** | The original `kimi-k2` series was discontinued 2026-05-25; K2.6 (released 2026-04-20) is still listed on the Kimi API platform alongside K2.7 Code and the new flagship `kimi-k3` (2026-07-16). Verify against the platform's live model list before changing. |

Note that a wrong model ID is invisible to Test Connection, because `validateCredential` only does `GET /models` (which lists models and never validates a specific one) while the real request POSTs with the configured model. That asymmetry is what let a retired model ID sit unnoticed.

- Refresh the presets, and prefer pinning to IDs the provider documents as stable rather than bare aliases that silently move.
- Add a guard so this cannot recur silently: e.g. surface the provider's own `model_not_found`-class error as a specific, actionable `AIServiceError` ("this model is no longer available — pick another in Settings") instead of collapsing it into `.providerRejected`, and/or validate the configured model against `GET /models` during Test Connection so the failure is caught at setup time rather than at first real use.
- **Also fix the diagnostics gap this exposed:** `OpenAICompatibleChatProvider` has four `throw AIServiceError.malformedResponse` sites (response-shape mismatch in `chatContentData`, JSON decode failure, prompt encoding, and selected-word-not-in-candidates) that log **nothing at all**. Task 20 only instrumented `validateStatus` and `URLSessionHTTPClient`, so a 200-with-unexpected-body is currently as undiagnosable as the original bug was.

## Notes for Task 31 (Candidate settle window + VAD end-of-speech regression)

Device data, 2026-07-26 (iPhone 17 Pro Max, iOS 26.5.2):
- Utterances fail to end (never finalize) **~5–10% of the time in normal lookup**, and **~50% during candidate selection** — markedly worse than before Task 24.
- Task 24 lowered `endSpeechEnergyDropRatio` from `0.35` to `0.15`. This was correct for the mid-word-dip problem it targeted, but it narrows the end-detection margin (threshold moved from ~0.0073 to ~0.0044 at the measured ambient), which is the trade-off flagged in the Task 24 review. Measured this session: `ambient 0.000972`, `speech reference 0.016833`, computed end threshold `0.003351` — a quiet room, and it still worked there, so reproduce specifically in the noisier condition.
- Utterance latency measured at **1139 ms** for a single word this session, so a spoken selection command costs well over a second before it can even be parsed.

**Candidate-selection fallthrough.** `CandidateSelectionParser` was verified to parse `"first one"` correctly (`first` → index 0, `one` consumed as a trailing noun, returns 0), so the parser is not at fault. The failure is that `voiceSelectableCandidates` is already `nil` by the time the transcript finalizes: the 10s settle expiry runs `clearPendingAIRescue()`, so the utterance is then treated as a brand-new lookup and the app literally looks up the words "first one". The user reports decision time well under 5s, so the window is being consumed by something other than deliberation — likely the un-ending utterance plus recognition latency. Confirm with the device log (`Display settle period scheduled/expired` lines) before tuning.

- 10s is likely too short for "read several candidates → decide → speak" even in the good case; evaluate a longer window for `.ambiguous`, or no wall-clock expiry at all while candidates are on screen.
- Gap found while investigating: bare digits are unparseable as English ordinals. The recognizer transcribes "to"/"two" as `"2"`, but `englishOrdinals` only contains `"1st"/"2nd"/…` and the Chinese branch requires a literal `第` prefix, so a spoken `"2"` matches nothing. Decide whether bare digits should select a candidate (ambiguous with looking up a number) — do not just add them blindly.

**Follow-up device log, 2026-07-26 (closes the "confirm before tuning" ask above):** a later session's Xcode console (filtered on `settle`) showed `Display settle timer paused for a voice command` and `Display settle period scheduled for 10000 ms` **alternating repeatedly** in a tight sequence, rather than one schedule followed by one expiry. This is `pauseDisplaySettleTimer()` (fired from VAD `.speechStarted` per `isCandidateSelectionCommand`) and `scheduleDisplaySettlePeriod()` (re-armed after each `.speechEnded`/`.speechDiscarded`) trading off in a loop — i.e. the utterance-ending flakiness from this same task (~50% during candidate selection) is directly visible as repeated pause/reschedule cycles: VAD keeps firing onset (pause) and then failing to cleanly finalize, so the settle period keeps restarting rather than ever reaching either a clean expiry or a successful selection. This is independent evidence (not just the latency/threshold math above) that the VAD end-of-speech regression and the candidate-selection fallthrough are the same root cause manifesting twice, not two coincidental bugs — fixing the utterance-ending flakiness should fix both symptoms.

## Notes for Task 32 (Camera page context produces no lookup)

Device report 2026-07-26: photographing a page produces a reasonable OCR preview and the photo correctly never appears in Photos (privacy rule holds), but tapping **Use Page** returns to the reading screen showing the listening state and then no query or definition ever occurs.

- The wiring looks structurally correct on inspection (`CameraContextView` → `VoiceLexApp`'s `pageContext` state → `ReadingSessionView.onChange(of: pageContext?.id, initial: true)` → `viewModel.updatePageContext`), so this needs device logs rather than more code reading.
- Prime suspect worth checking first: the camera's capture session vs. the audio session. Opening the camera may interrupt `AVAudioSession`, driving `handle(interruption:)` to `.paused`; if the resume path doesn't fire on dismissal the UI can still read as "listening" while the audio pipeline is dead. Check whether VAD events appear in the log at all after Use Page.
- Also verify the related affordance the user could not confirm: the toolbar icon should switch from `camera` to `doc.text.viewfinder` once a page context is loaded.

## Device test results — 2026-07-26 (iPhone 17 Pro Max, iOS 26.5.2, `main` after Tasks 1–26)

Recorded so Codex has the same picture. Pass = verified working on device this session.

**Pass:** language switches live in Settings and persists across relaunch; number-pad Done dismisses the keyboard (Task 25 fix confirmed on device); cold start goes straight to listening with no model-download loop (permission flash is <0.5s and acceptable); continuous 3–5 word lookup; **immediately speaking a new word after a definition starts a fresh lookup** (Task 24's deadlock fix confirmed); definitions survive finger snaps, page turns, and knocking (Task 24's noise-protection fix confirmed); candidate list survives ambient noise; `first` / `the first one` / `choose the second option` parse; out-of-range ordinals keep the list; voice exit commands work (though slow); multi-sense display with `+N more` and scrolling; hide-English toggle; daily limit enforcement message; OCR preview correct and photo not persisted to Photos; ~15–20 lookups and ~5 minutes of continuous use without a crash.

**Failed / defects filed:** Ask AI never returns a result (Task 29); candidate selection falls through to a new lookup and utterances often don't end (Task 31); Use Page yields no lookup (Task 32); daily-limit field layout and range (Task 33); `gpt-5-mini` retired (Task 30).

**Memory:** 19.4 MB at launch → **41.5–42.1 MB** after this session's testing. No OOM this session, but the growth rate is worth folding into Task 27's analysis.

**Dictionary data-quality observations (source limitation, not code bugs — consistent with Task 26's measured 60% first-gloss hit rate):**
- `vape` is **absent** from the bundled FreeDict database, so recognition can never resolve it and the resolver falls back to the nearest-sounding candidate.
- `are` has exactly **one** sense in the database: `公亩` (the area unit). The verb "to be" reading is simply not present — this is missing data, not a mis-ordering, and explains the reported `vape → are → 公亩` chain.
- `spell` orders as 魅力 → 區間 → 病 → **拼** (4th) → 代替 → 等于. Task 23 only demoted proper nouns; it does not reorder common-vs-obscure senses *within* the same part of speech.
- Recognition also produced `hello → helro` and `to → 2`, i.e. the same consonant-confusion class already documented for the on-device model.
