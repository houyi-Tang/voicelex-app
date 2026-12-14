# Swift 6 App-Target Migration

Task 28 removes the App and test targets' Swift 6 concurrency errors without
changing the `SpeechRecognizing` protocol or copying audio samples on the hot
path.

## Code Changes

- `AppleSpeechAnalyzerService.append(_:)` is a nonisolated protocol witness. It
  transfers the caller-owned `AVAudioPCMBuffer` through a narrowly scoped
  `@unchecked Sendable` box, then yields it from the recognizer actor.
- `MockSpeechRecognizer.append(_:)` crosses the actor boundary only to update
  its counter; it does not transfer the non-Sendable buffer.
- `AudioCaptureService` replaces captured mutable closure state with a
  lock-protected, single-consumption converter input provider.
- Pure value types and synchronous, Sendable security abstractions that were
  unintentionally bound to the project's default MainActor isolation are
  explicitly `nonisolated`.

The audio transfer is sound under VoiceLex's existing ownership rule: capture
allocates a converted output buffer, VAD reads it, and recognizer append is the
caller's final use. VoiceLex does not access or mutate the buffer afterward.

## Required Xcode Step

The repository rules prohibit editing `project.pbxproj` directly. After merging
Task 28:

1. Open `VoiceLex.xcodeproj` in Xcode.
2. Select the **VoiceLex** target, open **Build Settings**, search for
   **Swift Language Version**, and choose **Swift 6** for Debug and Release.
3. Repeat the same setting for the **VoiceLexTests** target.
4. Keep **Default Actor Isolation** set to **MainActor**.
5. Clean the build folder, then build and run the test suite.

Swift 6 enables complete concurrency checking by default. No deployment target,
signing, capability, or entitlement change is required.

## Verification Commands

```sh
xcodebuild build \
  -project VoiceLex.xcodeproj \
  -scheme VoiceLex \
  -destination 'generic/platform=iOS Simulator' \
  SWIFT_VERSION=6.0 \
  SWIFT_STRICT_CONCURRENCY=complete

xcodebuild test \
  -project VoiceLex.xcodeproj \
  -scheme VoiceLex \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5' \
  SWIFT_VERSION=6.0 \
  SWIFT_STRICT_CONCURRENCY=complete \
  -only-testing:VoiceLexTests
```

The Release device-SDK build was also verified with code signing disabled.
Physical-device sign-off must still cover microphone latency, VAD onset/end,
utterance restart, interruption recovery, and a continuous soak.
