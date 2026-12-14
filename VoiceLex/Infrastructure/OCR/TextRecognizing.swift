@preconcurrency import CoreGraphics
import ImageIO
import VoiceLexCore

protocol TextRecognizing: Sendable {
    func recognizePage(
        in image: CGImage,
        orientation: CGImagePropertyOrientation
    ) async throws -> PageContext
}
