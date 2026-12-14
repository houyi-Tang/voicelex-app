import XCTest
@testable import VoiceLexCore

final class EditDistanceTests: XCTestCase {
    func testExactWordsHaveZeroDistance() {
        XCTAssertEqual(EditDistance.distance("melancholy", "melancholy"), 0)
    }

    func testSingleInsertionDistance() {
        XCTAssertEqual(EditDistance.distance("melancholy", "melancholyy"), 1)
    }

    func testSimilarityNormalizesByLongestWord() {
        XCTAssertEqual(EditDistance.similarity("cat", "cut"), 2.0 / 3.0, accuracy: 0.001)
    }
}
