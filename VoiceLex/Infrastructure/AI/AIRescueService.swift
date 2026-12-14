import Foundation
import VoiceLexCore

@MainActor
final class AIRescueService {
    private let keyStore: any APIKeyStoring
    private let providerResolver: () throws -> any AIProviding
    private let preferences: UserDefaults
    private let configuration: AIConfiguration

    init(
        keyStore: any APIKeyStoring,
        aiProvider: any AIProviding,
        preferences: UserDefaults = .standard
    ) {
        self.keyStore = keyStore
        self.providerResolver = { aiProvider }
        self.preferences = preferences
        self.configuration = .default
    }

    private init(
        keyStore: any APIKeyStoring,
        preferences: UserDefaults,
        providerResolver: @escaping () throws -> any AIProviding
    ) {
        self.keyStore = keyStore
        self.providerResolver = providerResolver
        self.preferences = preferences
        self.configuration = .default
    }

    convenience init(preferences: UserDefaults = .standard) {
        let factory = AIProviderFactory()
        self.init(keyStore: APIKeyStore(), preferences: preferences) {
            let provider = AIProviderPreferences.selectedProvider(in: preferences)
            let profile = try AIProviderPreferences.profile(for: provider, in: preferences)
            return try factory.makeProvider(profile: profile)
        }
    }

    var automaticRescueEnabled: Bool {
        preferences.bool(forKey: AISettingsKeys.automaticRescueEnabled)
    }

    var allowsTextContextUpload: Bool {
        preferences.bool(forKey: AISettingsKeys.allowTextContextUpload)
    }

    func hasCredential() -> Bool {
        guard let provider = try? providerResolver() else { return false }
        return (try? keyStore.load(for: provider.provider)) != nil
    }

    func shouldAutomaticallyResolve(_ request: AIWordResolutionRequest) -> Bool {
        guard automaticRescueEnabled,
              requestCountToday < dailyRequestLimit,
              (request.candidates.map(\.score).max() ?? 1) < configuration.aiEscalationThreshold else {
            return false
        }

        let fingerprint = requestFingerprint(request)
        let lastFingerprint = preferences.string(forKey: AISettingsKeys.lastAutomaticRequestFingerprint)
        if fingerprint == lastFingerprint {
            return false
        }

        let lastRequestDate = preferences.object(forKey: AISettingsKeys.lastAutomaticRequestDate) as? Date
        if let lastRequestDate {
            let elapsed = Date().timeIntervalSince(lastRequestDate)
            if elapsed < configuration.automaticRescueCooldown {
                return false
            }
        }
        return true
    }

    func resolveWord(_ request: AIWordResolutionRequest) async throws -> AIWordResolutionResponse {
        let aiProvider = try providerResolver()
        guard let key = try keyStore.load(for: aiProvider.provider), !key.isEmpty else {
            throw AIServiceError.noCredential
        }
        guard requestCountToday < dailyRequestLimit else {
            throw AIServiceError.dailyLimitReached
        }
        // Attempts count toward the daily cap, including failures. This prevents a bad key or
        // unavailable endpoint from creating an unbounded paid-request retry loop; the local
        // candidate path remains available after every failure.
        recordRequest(request)
        return try await aiProvider.resolveWord(request, apiKey: key)
    }

    private var dailyRequestLimit: Int {
        let storedLimit = preferences.integer(forKey: AISettingsKeys.dailyRequestLimit)
        return storedLimit == 0
            ? configuration.defaultDailyRequestLimit
            : configuration.clampedDailyRequestLimit(storedLimit)
    }

    private var requestCountToday: Int {
        guard let date = preferences.object(forKey: AISettingsKeys.requestCountDate) as? Date,
              Calendar.current.isDateInToday(date) else {
            return 0
        }
        return preferences.integer(forKey: AISettingsKeys.requestCount)
    }

    private func recordRequest(_ request: AIWordResolutionRequest) {
        preferences.set(requestCountToday + 1, forKey: AISettingsKeys.requestCount)
        preferences.set(Date(), forKey: AISettingsKeys.requestCountDate)
        preferences.set(Date(), forKey: AISettingsKeys.lastAutomaticRequestDate)
        preferences.set(
            requestFingerprint(request),
            forKey: AISettingsKeys.lastAutomaticRequestFingerprint
        )
    }

    private func requestFingerprint(_ request: AIWordResolutionRequest) -> String {
        let words = request.candidates.map(\.word).joined(separator: ",")
        // Provider-specific keys should each get one automatic rescue opportunity.
        let provider = (try? providerResolver())?.provider.rawValue ?? "unavailable"
        return "\(provider)|\(request.mode.rawValue)|\(request.transcript.lowercased())|\(words)"
    }
}
