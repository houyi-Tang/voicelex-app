import AVFAudio
import Speech

nonisolated struct SystemVoicePermissionRequester: VoicePermissionRequesting {
    typealias PermissionRequest<Value> = @Sendable (@escaping @Sendable (Value) -> Void) -> Void

    private let requestMicrophone: PermissionRequest<Bool>
    private let requestSpeech: PermissionRequest<SFSpeechRecognizerAuthorizationStatus>

    init(
        requestMicrophone: @escaping PermissionRequest<Bool> = {
            AVAudioApplication.requestRecordPermission(completionHandler: $0)
        },
        requestSpeech: @escaping PermissionRequest<SFSpeechRecognizerAuthorizationStatus> = {
            SFSpeechRecognizer.requestAuthorization($0)
        }
    ) {
        self.requestMicrophone = requestMicrophone
        self.requestSpeech = requestSpeech
    }

    func requestPermissions() async throws(AppError) {
        guard await result(of: requestMicrophone) else {
            throw .microphonePermissionDenied
        }
        guard await result(of: requestSpeech) == .authorized else {
            throw .speechPermissionDenied
        }
    }

    private func result<Value: Sendable>(of request: PermissionRequest<Value>) async -> Value {
        await withCheckedContinuation { continuation in
            // The system can call this on a background queue, including after a cached grant.
            request { @Sendable value in
                continuation.resume(returning: value)
            }
        }
    }
}
