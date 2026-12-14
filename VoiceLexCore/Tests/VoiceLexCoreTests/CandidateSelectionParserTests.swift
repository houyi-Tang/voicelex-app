import XCTest
@testable import VoiceLexCore

final class CandidateSelectionParserTests: XCTestCase {
    private let parser = CandidateSelectionParser()

    func testParsesNaturalEnglishSelectionCommands() {
        XCTAssertEqual(parser.parse("the first one"), 0)
        XCTAssertEqual(parser.parse("select the second candidate"), 1)
        XCTAssertEqual(parser.parse("Please pick third option."), 2)
        XCTAssertEqual(parser.parse("I choose the first one"), 0)
        XCTAssertEqual(parser.parse("I want the second option"), 1)
    }

    func testParsesStandaloneAndNumericEnglishOrdinals() {
        XCTAssertEqual(parser.parse("first"), 0)
        XCTAssertEqual(parser.parse("2nd"), 1)
        XCTAssertEqual(parser.parse("choose the 10th one"), 9)
        XCTAssertEqual(parser.parse("2"), 1)
        XCTAssertEqual(parser.parse("choose 3"), 2)
    }

    func testParsesSimplifiedChineseSelectionCommands() {
        XCTAssertEqual(parser.parse("第一个"), 0)
        XCTAssertEqual(parser.parse("选择第二个候选"), 1)
        XCTAssertEqual(parser.parse("请 选 择 第 3 个 选 项"), 2)
        XCTAssertEqual(parser.parse("我选第一个"), 0)
        XCTAssertEqual(parser.parse("第一个候选词"), 0)
    }

    func testParsesTraditionalChineseSelectionCommands() {
        XCTAssertEqual(parser.parse("第一個"), 0)
        XCTAssertEqual(parser.parse("請選擇第二個候選"), 1)
        XCTAssertEqual(parser.parse("選第3項"), 2)
    }

    func testDoesNotConsumeOrdinaryLookupPhrases() {
        XCTAssertNil(parser.parse("first aid"))
        XCTAssertNil(parser.parse("one"))
        XCTAssertNil(parser.parse("第二章"))
        XCTAssertNil(parser.parse("选择 melancholy"))
    }

    func testEmptyAndIncompleteCommandsDoNotMatch() {
        XCTAssertNil(parser.parse(""))
        XCTAssertNil(parser.parse("select"))
        XCTAssertNil(parser.parse("第"))
    }
}
