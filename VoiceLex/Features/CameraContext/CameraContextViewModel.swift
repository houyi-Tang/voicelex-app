import Observation
import UIKit
import VoiceLexCore

@MainActor
@Observable
final class CameraContextViewModel {
    private(set) var pageContext: PageContext?
    private(set) var isProcessing = false
    var error: AppError?

    private let recognizer: any TextRecognizing

    init(recognizer: (any TextRecognizing)? = nil) {
        self.recognizer = recognizer ?? VisionOCRService()
    }

    func process(_ image: UIImage) async {
        guard let cgImage = image.cgImage else {
            error = .invalidCameraImage
            return
        }

        isProcessing = true
        defer { isProcessing = false }

        do {
            let context = try await recognizer.recognizePage(
                in: cgImage,
                orientation: image.imageOrientation.cgImagePropertyOrientation
            )
            pageContext = context
            error = nil
        } catch let appError as AppError {
            error = appError
        } catch {
            self.error = .ocrRecognitionFailed(String(describing: error))
        }
    }

    func reportCameraUnavailable() {
        error = .cameraUnavailable
    }
}
