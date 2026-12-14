import UIKit
import XCTest
import VoiceLexCore
@testable import VoiceLex

@MainActor
final class CameraContextViewModelTests: XCTestCase {
    private enum TestFailure: Error, Sendable {
        case failed
    }

    private struct ThrowingTextRecognizer: TextRecognizing {
        func recognizePage(
            in image: CGImage,
            orientation: CGImagePropertyOrientation
        ) async throws -> PageContext {
            throw TestFailure.failed
        }
    }

    func testSuccessfulRecognitionPublishesPageContext() async {
        let context = makeContext()
        let viewModel = CameraContextViewModel(recognizer: MockTextRecognizer(context: context))

        await viewModel.process(makeImage())

        XCTAssertEqual(viewModel.pageContext, context)
        XCTAssertNil(viewModel.error)
        XCTAssertFalse(viewModel.isProcessing)
    }

    func testAppErrorPassesThroughUnchanged() async {
        let viewModel = CameraContextViewModel(
            recognizer: MockTextRecognizer(error: .ocrNoTextFound)
        )

        await viewModel.process(makeImage())

        XCTAssertEqual(viewModel.error, .ocrNoTextFound)
        XCTAssertNil(viewModel.pageContext)
        XCTAssertFalse(viewModel.isProcessing)
    }

    func testUnknownErrorIsWrappedAsOCRRecognitionFailure() async {
        let viewModel = CameraContextViewModel(recognizer: ThrowingTextRecognizer())

        await viewModel.process(makeImage())

        guard case .ocrRecognitionFailed(let reason) = viewModel.error else {
            return XCTFail("Expected an OCR recognition failure, got \(String(describing: viewModel.error))")
        }
        XCTAssertTrue(reason.contains("failed"))
        XCTAssertFalse(viewModel.isProcessing)
    }

    func testInvalidImageIsRejectedBeforeRecognition() async {
        let viewModel = CameraContextViewModel(
            recognizer: MockTextRecognizer(context: makeContext())
        )

        await viewModel.process(UIImage())

        XCTAssertEqual(viewModel.error, .invalidCameraImage)
        XCTAssertNil(viewModel.pageContext)
        XCTAssertFalse(viewModel.isProcessing)
    }

    func testCameraUnavailablePublishesTypedError() {
        let viewModel = CameraContextViewModel(
            recognizer: MockTextRecognizer(context: makeContext())
        )

        viewModel.reportCameraUnavailable()

        XCTAssertEqual(viewModel.error, .cameraUnavailable)
    }

    private func makeContext() -> PageContext {
        OCRTextNormalizer().pageContext(
            from: [
                OCRLine(
                    text: "Melancholy fades.",
                    confidence: 1,
                    boundingBox: OCRBoundingBox(x: 0, y: 0, width: 1, height: 0.1)
                )
            ]
        )
    }

    private func makeImage() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
    }
}
