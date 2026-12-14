import XCTest
import VoiceLexCore
@testable import VoiceLex

@MainActor
final class AIRescueServiceTests: XCTestCase {
    func testAutomaticRescueSuppressesImmediateDuplicate() async throws {
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        preferences.set(true, forKey: AISettingsKeys.automaticRescueEnabled)
        let service = try await makeService(preferences: preferences)
        let request = wordRequest()

        XCTAssertTrue(service.shouldAutomaticallyResolve(request))
        _ = try await service.resolveWord(request)
        XCTAssertFalse(service.shouldAutomaticallyResolve(request))
    }

    func testAutomaticRescueSuppressesDuplicateAfterCooldownExpires() async throws {
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        preferences.set(true, forKey: AISettingsKeys.automaticRescueEnabled)
        let service = try await makeService(preferences: preferences)
        let request = wordRequest()

        _ = try await service.resolveWord(request)
        preferences.set(
            Date(timeIntervalSinceNow: -AIConfiguration.default.automaticRescueCooldown - 1),
            forKey: AISettingsKeys.lastAutomaticRequestDate
        )

        XCTAssertFalse(
            service.shouldAutomaticallyResolve(request),
            "An identical request stays deduplicated after the independent cooldown expires"
        )
    }

    func testAutomaticRescueRequiresTopScoreBelowEscalationThreshold() async throws {
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        preferences.set(true, forKey: AISettingsKeys.automaticRescueEnabled)
        let service = try await makeService(preferences: preferences)
        let strongRequest = AIWordResolutionRequest(
            mode: .auto,
            transcript: "melody",
            candidates: [AIWordCandidate(word: "melody", score: 0.9)]
        )

        XCTAssertFalse(service.shouldAutomaticallyResolve(strongRequest))
    }

    func testDailyLimitStopsFurtherRequestsWithoutDeletingKey() async throws {
        let suiteName = #function
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { preferences.removePersistentDomain(forName: suiteName) }
        preferences.set(1, forKey: AISettingsKeys.dailyRequestLimit)
        let service = try await makeService(preferences: preferences)
        let request = wordRequest()

        _ = try await service.resolveWord(request)

        do {
            _ = try await service.resolveWord(request)
            XCTFail("Expected daily request limit")
        } catch let error as AIServiceError {
            XCTAssertEqual(error, .dailyLimitReached)
        }
        XCTAssertTrue(service.hasCredential())
    }

    private func makeService(preferences: UserDefaults) async throws -> AIRescueService {
        let keyStore = APIKeyStore(secureStore: MockSecureStore())
        try keyStore.save("test-key", for: .openAI)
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
        return AIRescueService(
            keyStore: keyStore,
            aiProvider: provider,
            preferences: preferences
        )
    }

    private func wordRequest() -> AIWordResolutionRequest {
        AIWordResolutionRequest(
            mode: .auto,
            transcript: "mel",
            candidates: [AIWordCandidate(word: "melody", score: 0.5)]
        )
    }
}
