import SwiftUI
import VoiceLexCore
import XCTest
@testable import VoiceLex

@MainActor
final class AISettingsViewTests: XCTestCase {
    func testSettingsCopyImmediatelyFollowsSharedLanguageBinding() {
        var selectedLanguage = AppLanguage.english.rawValue
        let languageBinding = Binding(
            get: { selectedLanguage },
            set: { selectedLanguage = $0 }
        )
        let view = AISettingsView(
            selectedLanguage: languageBinding,
            viewModel: makeViewModel()
        )

        XCTAssertEqual(view.localizedString("settings.title"), "Settings")

        selectedLanguage = AppLanguage.simplifiedChinese.rawValue

        XCTAssertEqual(view.localizedString("settings.title"), "设置")
        XCTAssertEqual(
            view.localizedString("settings.aiRescue.dailyLimitLabel"),
            "每日请求上限"
        )
        XCTAssertEqual(
            view.localizedString("settings.definition.hideEnglish"),
            "隐藏英文释义"
        )
    }

    func testDailyRequestLimitClampMatchesControlRange() {
        let configuration = AIConfiguration.default

        XCTAssertEqual(configuration.clampedDailyRequestLimit(-1), 1)
        XCTAssertEqual(configuration.clampedDailyRequestLimit(500), 500)
        XCTAssertEqual(configuration.clampedDailyRequestLimit(1_000), 999)
    }

    func testNumberPadFieldBuildsAnExplicitDoneAccessory() {
        let toolbar = NumberPadTextField.makeInputAccessoryToolbar(
            doneTitle: "Done",
            target: nil,
            action: nil
        )

        XCTAssertEqual(toolbar.items?.count, 2)
        XCTAssertEqual(toolbar.items?.last?.title, "Done")
        XCTAssertEqual(toolbar.items?.last?.style, .prominent)
    }

    func testNumberPadFieldAllowsItsUIKitContentToFitACompactSwiftUIFrame() {
        let textField = UITextField()

        NumberPadTextField.configureCompactSizing(textField)

        XCTAssertTrue(textField.clipsToBounds)
        XCTAssertEqual(
            textField.contentHuggingPriority(for: .horizontal),
            .defaultLow
        )
        XCTAssertEqual(
            textField.contentCompressionResistancePriority(for: .horizontal),
            .defaultLow
        )
    }

    private func makeViewModel() -> AISettingsViewModel {
        AISettingsViewModel(
            keyStore: APIKeyStore(secureStore: MockSecureStore()),
            aiProvider: MockAIProvider()
        )
    }
}
