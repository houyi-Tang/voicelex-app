import XCTest
@testable import VoiceLexCore

final class OCRTextNormalizerTests: XCTestCase {
    private let normalizer = OCRTextNormalizer()
    private let box = OCRBoundingBox(x: 0.1, y: 0.2, width: 0.8, height: 0.1)

    func testMergesWordHyphenatedAcrossLines() {
        let context = normalizer.pageContext(from: [
            line("A melan-"),
            line("choly tune remained.")
        ])

        XCTAssertEqual(context.normalizedText, "A melancholy tune remained.")
        XCTAssertEqual(context.tokens.map(\.normalizedText), ["a", "melancholy", "tune", "remained"])
        XCTAssertEqual(context.tokens[1].sourceLineIndices, [0, 1])
        XCTAssertEqual(context.tokens[1].boundingBoxes.count, 2)
    }

    func testLineEndingEmDashDoesNotMergeAdjacentWords() {
        let context = normalizer.pageContext(from: [
            line("He paused \u{2014}"),
            line("then spoke. The end came.")
        ])

        XCTAssertEqual(context.normalizedText, "He paused - then spoke. The end came.")
        XCTAssertEqual(
            context.tokens.map(\.normalizedText),
            ["he", "paused", "then", "spoke", "the", "end", "came"]
        )
        XCTAssertEqual(context.sentences[0].tokenIndices, [0, 1, 2, 3])
        XCTAssertEqual(context.sentences[1].tokenIndices, [4, 5, 6])
    }

    func testPunctuationAtNextLineStartPreventsHyphenMergeInTextAndTokens() {
        let context = normalizer.pageContext(from: [
            line("A melan-"),
            line("(choly) tune.")
        ])

        XCTAssertEqual(context.normalizedText, "A melan- (choly) tune.")
        XCTAssertEqual(context.tokens.map(\.normalizedText), ["a", "melan", "choly", "tune"])
        XCTAssertEqual(context.sentences[0].tokenIndices, [0, 1, 2, 3])
    }

    func testEmptyOCRLineDoesNotMakeTextAndTokensDisagree() {
        let context = normalizer.pageContext(from: [
            line("A melan-"),
            line("  "),
            line("choly tune.")
        ])

        XCTAssertEqual(context.normalizedText, "A melancholy tune.")
        XCTAssertEqual(context.tokens.map(\.normalizedText), ["a", "melancholy", "tune"])
        XCTAssertEqual(context.tokens[1].sourceLineIndices, [0, 2])
    }

    func testPreservesInternalHyphensAndApostrophes() {
        let context = normalizer.pageContext(from: [
            line("The well-known writer couldn't stay.")
        ])

        XCTAssertEqual(
            context.tokens.map(\.normalizedText),
            ["the", "well-known", "writer", "couldn't", "stay"]
        )
    }

    func testNormalizesTypographicPunctuationAndWhitespace() {
        let context = normalizer.pageContext(from: [
            line("  She   said, \u{201C}don\u{2019}t wait\u{201D}.  ")
        ])

        XCTAssertEqual(context.normalizedText, "She said, \"don't wait\".")
    }

    func testFiltersStandalonePageNumberFromNormalizedContent() {
        let context = normalizer.pageContext(from: [
            line("Chapter text."),
            line("127")
        ])

        XCTAssertEqual(context.rawText, "Chapter text.\n127")
        XCTAssertEqual(context.normalizedText, "Chapter text.")
        XCTAssertEqual(context.tokens.map(\.normalizedText), ["chapter", "text"])
    }

    func testBuildsStableUniqueWordListAndSentenceMapping() {
        let context = normalizer.pageContext(from: [
            line("Melancholy fades."),
            line("Melancholy returns!")
        ])

        XCTAssertEqual(context.uniqueWords, ["melancholy", "fades", "returns"])
        XCTAssertEqual(context.sentences.count, 2)
        XCTAssertEqual(
            context.sentences(containing: "melancholy").map(\.text),
            ["Melancholy fades.", "Melancholy returns!"]
        )
    }

    func testClampsVisionScoresAndCoordinates() {
        let line = OCRLine(
            text: "word",
            confidence: 2,
            boundingBox: OCRBoundingBox(x: -1, y: 0.5, width: 2, height: 0.2)
        )

        XCTAssertEqual(line.confidence, 1)
        XCTAssertEqual(line.boundingBox.x, 0)
        XCTAssertEqual(line.boundingBox.width, 1)
    }

    private func line(_ text: String) -> OCRLine {
        OCRLine(text: text, confidence: 0.95, boundingBox: box)
    }
}
