import Foundation

public struct OCRLine: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let text: String
    public let confidence: Double
    public let boundingBox: OCRBoundingBox

    public init(
        id: UUID = UUID(),
        text: String,
        confidence: Double,
        boundingBox: OCRBoundingBox
    ) {
        self.id = id
        self.text = text
        self.confidence = min(max(confidence, 0), 1)
        self.boundingBox = boundingBox
    }
}
