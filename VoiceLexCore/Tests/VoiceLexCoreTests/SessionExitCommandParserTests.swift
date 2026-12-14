import XCTest
@testable import VoiceLexCore

final class SessionExitCommandParserTests: XCTestCase {
    private let parser = SessionExitCommandParser()

    func testMatchesEnglishExitCommandsAsWholeUtterances() {
        for command in ["stop", "Cancel.", "never mind", "nevermind", "NEXT!"] {
            XCTAssertTrue(parser.matches(command), command)
        }
    }

    func testMatchesSimplifiedAndTraditionalChineseExitCommands() {
        for command in ["取消", "下一个", "下一個。", "算 了"] {
            XCTAssertTrue(parser.matches(command), command)
        }
    }

    func testDoesNotConsumeOrdinaryLookupPhrases() {
        for transcript in ["stop sign", "next chapter", "cancellation", "下一个单词", "算了吧"] {
            XCTAssertFalse(parser.matches(transcript), transcript)
        }
    }

    func testEmptyInputDoesNotMatch() {
        XCTAssertFalse(parser.matches(""))
        XCTAssertFalse(parser.matches("   "))
    }
}
