@preconcurrency import CoreGraphics
import ImageIO
import Vision
import VoiceLexCore

actor VisionOCRService: TextRecognizing {
    private let normalizer: OCRTextNormalizer
    private let readingOrder: OCRReadingOrder

    init(
        normalizer: OCRTextNormalizer = OCRTextNormalizer(),
        readingOrder: OCRReadingOrder = OCRReadingOrder()
    ) {
        self.normalizer = normalizer
        self.readingOrder = readingOrder
    }

    func recognizePage(
        in image: CGImage,
        orientation: CGImagePropertyOrientation
    ) async throws -> PageContext {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = true

        do {
            let handler = VNImageRequestHandler(
                cgImage: image,
                orientation: orientation,
                options: [:]
            )
            try handler.perform([request])
        } catch {
            throw AppError.ocrRecognitionFailed(String(describing: error))
        }

        let lines = (request.results ?? []).compactMap { observation -> OCRLine? in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox
            return OCRLine(
                text: candidate.string,
                confidence: Double(candidate.confidence),
                boundingBox: OCRBoundingBox(
                    x: box.origin.x,
                    y: box.origin.y,
                    width: box.width,
                    height: box.height
                )
            )
        }

        guard !lines.isEmpty else { throw AppError.ocrNoTextFound }
        return normalizer.pageContext(from: readingOrder.ordered(lines))
    }
}
