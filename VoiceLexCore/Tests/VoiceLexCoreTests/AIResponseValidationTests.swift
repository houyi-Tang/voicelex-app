import XCTest
@testable import VoiceLexCore

final class AIResponseValidationTests: XCTestCase {
    func testDecodesValidWordResolutionResponse() throws {
        let data = Data(
            #"{"selected_word":"melancholy","confidence":0.93,"reason_code":"page_match"}"#.utf8
        )

        let response = try JSONDecoder().decode(AIWordResolutionResponse.self, from: data)

        XCTAssertEqual(response.selectedWord, "melancholy")
        XCTAssertEqual(response.confidence, 0.93)
        XCTAssertEqual(response.reasonCode, "page_match")
    }

    func testRejectsOutOfRangeConfidence() {
        let data = Data(
            #"{"selected_word":"melancholy","confidence":1.2,"reason_code":"page_match"}"#.utf8
        )

        XCTAssertThrowsError(try JSONDecoder().decode(AIWordResolutionResponse.self, from: data))
    }

    func testRejectsEmptyContextExplanation() {
        let data = Data(
            #"{"word":"melancholy","part_of_speech":"noun","explanation":"","note":null}"#.utf8
        )

        XCTAssertThrowsError(try JSONDecoder().decode(AIContextExplanation.self, from: data))
    }
}
