import Foundation

public enum AIServiceError: Error, Equatable, LocalizedError, Sendable {
    case noCredential
    case invalidCredential
    case rateLimited
    case quotaExceeded
    case networkUnavailable
    case timeout
    case malformedResponse
    case modelUnavailable
    case providerRejected
    case invalidConfiguration
    case responseTooLarge
    case unsupportedProvider
    case dailyLimitReached

    public var errorDescription: String? {
        switch self {
        case .noCredential:
            "Add an API key before testing the connection."
        case .invalidCredential:
            "The API key was rejected. Check it and try again."
        case .rateLimited:
            "The provider is rate limiting requests. Try again later."
        case .quotaExceeded:
            "The provider reports that this account has no available quota."
        case .networkUnavailable:
            "The network is unavailable. Local lookup still works."
        case .timeout:
            "The provider took too long to respond."
        case .malformedResponse:
            "The provider returned an invalid response."
        case .modelUnavailable:
            "This AI model is unavailable. Update VoiceLex, or choose another provider in Settings."
        case .providerRejected:
            "The provider rejected the request."
        case .invalidConfiguration:
            "Enter a valid HTTPS base URL and model before testing the connection."
        case .responseTooLarge:
            "The provider response exceeded the safety limit."
        case .unsupportedProvider:
            "This provider is not available yet."
        case .dailyLimitReached:
            "The daily AI request limit has been reached. Local lookup still works."
        }
    }
}
