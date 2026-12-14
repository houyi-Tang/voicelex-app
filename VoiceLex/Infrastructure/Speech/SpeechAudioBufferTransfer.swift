@preconcurrency import AVFAudio

/// Transfers an audio buffer into the speech-recognizer actor without copying its samples.
///
/// `AVAudioPCMBuffer` is not declared `Sendable`, but VoiceLex gives each converted capture
/// buffer a single-owner lifecycle: VAD reads it first, then `SpeechRecognizing.append(_:)`
/// is its final use on the caller's isolation domain. VoiceLex does not access it afterward.
nonisolated struct SpeechAudioBufferTransfer: @unchecked Sendable {
    let buffer: AVAudioPCMBuffer

    init(_ buffer: AVAudioPCMBuffer) {
        self.buffer = buffer
    }
}
