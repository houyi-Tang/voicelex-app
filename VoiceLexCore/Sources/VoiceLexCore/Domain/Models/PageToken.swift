import Foundation

public struct PageToken: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let text: String
    public let normalizedText: String
    public let sourceLineIndices: [Int]
    public let boundingBoxes: [OCRBoundingBox]
    public let sentenceIndex: Int

    public init(
        id: UUID = UUID(),
        text: String,
        normalizedText: String,
        sourceLineIndices: [Int],
        boundingBoxes: [OCRBoundingBox],
        sentenceIndex: Int
    ) {
        self.id = id
        self.text = text
        self.normalizedText = normalizedText
        self.sourceLineIndices = sourceLineIndices
        self.boundingBoxes = boundingBoxes
        self.sentenceIndex = sentenceIndex
    }
}
