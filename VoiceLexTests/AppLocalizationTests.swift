import Foundation
import VoiceLexCore
import XCTest
@testable import VoiceLex

final class AppLocalizationTests: XCTestCase {
    private let english = Locale(identifier: "en")
    private let simplifiedChinese = Locale(identifier: "zh-Hans")

    func testExplicitLanguagesResolveToExpectedLocales() {
        XCTAssertEqual(AppLanguage.english.locale.language.languageCode?.identifier, "en")
        XCTAssertEqual(
            AppLanguage.simplifiedChinese.locale.language.languageCode?.identifier,
            "zh"
        )
        XCTAssertEqual(
            AppLanguage.simplifiedChinese.locale.language.script?.identifier,
            "Hans"
        )
    }

    func testStatusTextUsesSelectedLanguage() {
        XCTAssertEqual(ReadingSessionState.idle.statusText(locale: english), "Idle")
        XCTAssertEqual(
            ReadingSessionState.idle.statusText(locale: simplifiedChinese),
            "空闲"
        )
        XCTAssertEqual(
            ReadingSessionState.preparingSpeechRecognition.statusText(
                locale: simplifiedChinese
            ),
            "正在准备语音识别…"
        )
    }

    func testDynamicErrorsUseSelectedLanguage() {
        XCTAssertEqual(
            UserFacingError.ai(.networkUnavailable).message(locale: english),
            "The network is unavailable. Local lookup still works."
        )
        XCTAssertEqual(
            UserFacingError.ai(.networkUnavailable).message(locale: simplifiedChinese),
            "网络不可用，本地查词仍可使用。"
        )
        XCTAssertEqual(
            UserFacingError.ai(.modelUnavailable).message(locale: english),
            "This AI model is unavailable. Update VoiceLex, or choose another provider in Settings."
        )
        XCTAssertEqual(
            UserFacingError.ai(.modelUnavailable).message(locale: simplifiedChinese),
            "此 AI 模型不可用，请更新 VoiceLex，或在设置中选择其他服务商。"
        )
        XCTAssertEqual(
            AppError.secureStorageFailure.localizedDescription(locale: simplifiedChinese),
            "无法安全存储 API 密钥。"
        )
        XCTAssertEqual(
            AppError.dictionaryResourceMissing.localizedDescription(locale: english),
            "The offline dictionary is missing. Reinstall VoiceLex."
        )
        XCTAssertEqual(
            AppError.dictionarySchemaUnsupported.localizedDescription(
                locale: simplifiedChinese
            ),
            "此离线词典需要更新版本的 VoiceLex。"
        )
    }

    func testFormattedValuesPreserveNumbersInBothLanguages() {
        XCTAssertEqual(
            AppLocalization.formatted(
                "reading.latency",
                locale: english,
                arguments: 948
            ),
            "Last utterance latency: 948 ms"
        )
        XCTAssertEqual(
            AppLocalization.formatted(
                "reading.latency",
                locale: simplifiedChinese,
                arguments: 948
            ),
            "上次语句延迟：948 毫秒"
        )
        XCTAssertEqual(
            AppLocalization.formatted(
                "definition.moreSenses",
                locale: simplifiedChinese,
                arguments: 3
            ),
            "另外 3 个释义"
        )
    }

    func testLanguageAndProviderNamesAreLocalized() {
        XCTAssertEqual(
            AppLanguage.system.displayName(locale: simplifiedChinese),
            "跟随系统"
        )
        XCTAssertEqual(
            AppLocalization.providerName(.customOpenAICompatible, locale: simplifiedChinese),
            "自定义"
        )
        XCTAssertEqual(AppLocalization.providerName(.deepSeek, locale: simplifiedChinese), "DeepSeek")
    }
}
