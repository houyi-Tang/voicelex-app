import XCTest
@testable import VoiceLexCore

final class OCRReadingOrderTests: XCTestCase {
    private let readingOrder = OCRReadingOrder()

    func testOrdersRowsTopToBottomAndEachRowLeftToRight() {
        let bottom = line("bottom", x: 0.1, y: 0.2)
        let topRight = line("top right", x: 0.6, y: 0.8)
        let topLeft = line("top left", x: 0.1, y: 0.81)

        let result = readingOrder.ordered([bottom, topRight, topLeft])

        XCTAssertEqual(result.map(\.text), ["top left", "top right", "bottom"])
    }

    func testNearRowsUseStableAnchorBandsInsteadOfPairwiseToleranceComparator() {
        let a = line("A", x: 0.7, y: 0.85)
        let b = line("B", x: 0.1, y: 0.81)
        let c = line("C", x: 0.2, y: 0.77)

        let result = readingOrder.ordered([c, a, b])

        XCTAssertEqual(result.map(\.text), ["B", "A", "C"])
    }

    private func line(_ text: String, x: Double, y: Double) -> OCRLine {
        OCRLine(
            text: text,
            confidence: 1,
            boundingBox: OCRBoundingBox(x: x, y: y, width: 0.2, height: 0.1)
        )
    }
}
