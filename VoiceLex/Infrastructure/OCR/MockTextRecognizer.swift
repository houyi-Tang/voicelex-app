@preconcurrency import CoreGraphics
import ImageIO
import VoiceLexCore

struct MockTextRecognizer: TextRecognizing {
    private let context: PageContext?
    private let error: AppError?

    init(context: PageContext) {
        self.context = context
        self.error = nil
    }

    init(error: AppError) {
        self.context = nil
        self.error = error
    }

    func recognizePage(
        in image: CGImage,
        orientation: CGImagePropertyOrientation
    ) async throws -> PageContext {
        if let error { throw error }
        guard let context else { throw AppError.ocrNoTextFound }
        return context
    }
}
