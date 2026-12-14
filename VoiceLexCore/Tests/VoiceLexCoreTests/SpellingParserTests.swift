import XCTest
@testable import VoiceLexCore

final class SpellingParserTests: XCTestCase {
    private let parser = CommandParser()

    func testSpellCommandParsesDirectLetters() {
        let result = parser.parse("spell m e l a n c h o l y", mode: .auto)

        XCTAssertEqual(result, .spelledLetters(Array("melancholy")))
    }

    func testSpellCommandParsesLetterNames() {
        let transcript = "spell em ee el ay en see aitch oh el why"
        let result = parser.parse(transcript, mode: .auto)

        XCTAssertEqual(result, .spelledLetters(Array("melancholy")))
    }

    func testSpellCommandParsesRequiredHomophones() {
        let result = parser.parse("spell bee see sea dee gee jay kay cue queue are tea tee why you", mode: .auto)

        XCTAssertEqual(result, .spelledLetters(Array("bccdgjkqqrttyu")))
    }

    func testDoubleLetterParsesInAutoMode() {
        let result = parser.parse("double l", mode: .auto)

        XCTAssertEqual(result, .spelledLetters(["l", "l"]))
    }

    func testDoubleLetterParsesInsideSpellCommand() {
        let result = parser.parse("spell b a double l o o n", mode: .auto)

        XCTAssertEqual(result, .spelledLetters(Array("balloon")))
    }

    func testDoubleYouParsesAsW() {
        let result = parser.parse("spell double you", mode: .auto)

        XCTAssertEqual(result, .spelledLetters(["w"]))
    }

    func testDoubleUParsesAsW() {
        let result = parser.parse("spell double u", mode: .auto)

        XCTAssertEqual(result, .spelledLetters(["w"]))
    }

    func testHyphenatedDoubleUParsesAsW() {
        let result = parser.parse("spell double-u", mode: .auto)

        XCTAssertEqual(result, .spelledLetters(["w"]))
    }

    func testWordCommandParsesSpokenWord() {
        let result = parser.parse("word melancholy", mode: .auto)

        XCTAssertEqual(result, .spokenWord("melancholy"))
    }

    func testSpellModeParsesLettersWithoutCommand() {
        let result = parser.parse("em ee", mode: .spell)

        XCTAssertEqual(result, .spelledLetters(Array("me")))
    }

    func testWordModeKeepsTranscriptAsWordIntent() {
        let result = parser.parse("melancholy", mode: .word)

        XCTAssertEqual(result, .spokenWord("melancholy"))
    }

    func testHyphensAndPunctuationBecomePauses() {
        let result = parser.parse("spell M-E, L.", mode: .auto)

        XCTAssertEqual(result, .spelledLetters(Array("mel")))
    }

    func testUnknownSpellCommandReturnsUnknown() {
        let result = parser.parse("spell melancholy", mode: .auto)

        XCTAssertEqual(result, .unknown("spell melancholy"))
    }
}
