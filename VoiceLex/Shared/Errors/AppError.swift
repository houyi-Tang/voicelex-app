import Foundation

nonisolated enum AppError: Error, Equatable, LocalizedError, Sendable {
    case microphonePermissionDenied
    case speechPermissionDenied
    case speechRecognizerUnavailable
    case speechModelPreparationFailed(String)
    case audioSessionFailure(String)
    case audioEngineFailure(String)
    case cameraUnavailable
    case invalidCameraImage
    case ocrRecognitionFailed(String)
    case ocrNoTextFound
    case secureStorageFailure
    case dictionaryResourceMissing
    case dictionaryDatabaseInvalid
    case dictionarySchemaUnsupported
    case dictionaryQueryFailed

    var errorDescription: String? {
        localizedDescription(locale: .autoupdatingCurrent)
    }

    func localizedDescription(locale: Locale) -> String {
        switch self {
        case .microphonePermissionDenied:
            return AppLocalization.string("error.microphonePermission", locale: locale)
        case .speechPermissionDenied:
            return AppLocalization.string("error.speechPermission", locale: locale)
        case .speechRecognizerUnavailable:
            return AppLocalization.string("error.speechUnavailable", locale: locale)
        case .speechModelPreparationFailed:
            return AppLocalization.string("error.speechModelPreparation", locale: locale)
        case .audioSessionFailure(let reason):
            return AppLocalization.formatted(
                "error.audioSession",
                locale: locale,
                arguments: reason
            )
        case .audioEngineFailure(let reason):
            return AppLocalization.formatted(
                "error.audioEngine",
                locale: locale,
                arguments: reason
            )
        case .cameraUnavailable:
            return AppLocalization.string("error.cameraUnavailable", locale: locale)
        case .invalidCameraImage:
            return AppLocalization.string("error.invalidCameraImage", locale: locale)
        case .ocrRecognitionFailed:
            return AppLocalization.string("error.ocrRecognition", locale: locale)
        case .ocrNoTextFound:
            return AppLocalization.string("error.ocrNoText", locale: locale)
        case .secureStorageFailure:
            return AppLocalization.string("error.secureStorage", locale: locale)
        case .dictionaryResourceMissing:
            return AppLocalization.string("error.dictionary.missing", locale: locale)
        case .dictionaryDatabaseInvalid:
            return AppLocalization.string("error.dictionary.invalid", locale: locale)
        case .dictionarySchemaUnsupported:
            return AppLocalization.string("error.dictionary.schema", locale: locale)
        case .dictionaryQueryFailed:
            return AppLocalization.string("error.dictionary.query", locale: locale)
        }
    }
}
