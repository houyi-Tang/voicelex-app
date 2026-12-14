import Foundation
import Speech
import XCTest
@testable import VoiceLex

final class SpeechAssetInventoryManagerTests: XCTestCase {
    private actor InstallationRecorder {
        private(set) var callCount = 0

        func install() async throws {
            callCount += 1
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    func testConcurrentRequestsShareOneInstallationAndReuseReadyLocale() async throws {
        let recorder = InstallationRecorder()
        let manager = SpeechAssetInventoryManager { _, _ in
            try await recorder.install()
        }
        let locale = Locale(identifier: "en-US")
        let transcriber = SpeechTranscriber(
            locale: locale,
            preset: .progressiveTranscription
        )

        async let launchPreparation: Void = manager.ensureAssets(
            for: transcriber,
            locale: locale
        )
        async let startPreparation: Void = manager.ensureAssets(
            for: transcriber,
            locale: locale
        )
        _ = try await (launchPreparation, startPreparation)

        try await manager.ensureAssets(for: transcriber, locale: locale)

        let callCount = await recorder.callCount
        XCTAssertEqual(callCount, 1)
    }
}
