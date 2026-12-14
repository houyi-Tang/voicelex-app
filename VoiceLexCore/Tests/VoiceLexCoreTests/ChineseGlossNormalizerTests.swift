import XCTest
@testable import VoiceLexCore

final class ChineseGlossNormalizerTests: XCTestCase {
    func testTraditionalGlossBecomesSimplified() {
        XCTAssertEqual(ChineseGlossNormalizer.simplified("鮑魚"), "鲍鱼")
        XCTAssertEqual(ChineseGlossNormalizer.simplified("離開"), "离开")
        XCTAssertEqual(ChineseGlossNormalizer.simplified("元音變換"), "元音变换")
    }

    func testSimplifiedGlossIsUnchanged() {
        XCTAssertEqual(ChineseGlossNormalizer.simplified("走廊"), "走廊")
        XCTAssertEqual(ChineseGlossNormalizer.simplified("伊朗"), "伊朗")
    }

    func testSideBySideScriptsCollapseToOneItem() {
        XCTAssertEqual(ChineseGlossNormalizer.simplified("算盘；算盤"), "算盘")
        XCTAssertEqual(
            ChineseGlossNormalizer.simplified("外展神經；外展神经；外旋神經；外旋神经"),
            "外展神经；外旋神经"
        )
    }

    func testDistinctItemsKeepTheirSourceOrder() {
        XCTAssertEqual(ChineseGlossNormalizer.simplified("憂鬱；悲傷"), "忧郁；悲伤")
    }

    func testNonChineseTextPassesThrough() {
        XCTAssertEqual(ChineseGlossNormalizer.simplified(""), "")
        XCTAssertEqual(ChineseGlossNormalizer.simplified("DNA"), "DNA")
    }
}
