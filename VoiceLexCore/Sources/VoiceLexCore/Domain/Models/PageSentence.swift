import Foundation

public struct PageSentence: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let text: String
    public let normalizedText: String
    public let tokenIndices: [Int]

    public init(
        id: UUID = UUID(),
        text: String,
        normalizedText: String,
        tokenIndices: [Int]
    ) {
        self.id = id
        self.text = text
        self.normalizedText = normalizedText
        self.tokenIndices = tokenIndices
    }
}
