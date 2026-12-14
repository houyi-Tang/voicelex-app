import Foundation

public struct AIWordResolutionResponse: Codable, Equatable, Sendable {
    public let selectedWord: String
    public let confidence: Double
    public let reasonCode: String

    public init(selectedWord: String, confidence: Double, reasonCode: String) throws {
        let trimmedWord = selectedWord.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedReason = reasonCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedWord.isEmpty,
              confidence.isFinite,
              (0...1).contains(confidence),
              !trimmedReason.isEmpty else {
            throw AIServiceError.malformedResponse
        }
        self.selectedWord = trimmedWord
        self.confidence = confidence
        self.reasonCode = trimmedReason
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            selectedWord: container.decode(String.self, forKey: .selectedWord),
            confidence: container.decode(Double.self, forKey: .confidence),
            reasonCode: container.decode(String.self, forKey: .reasonCode)
        )
    }

    enum CodingKeys: String, CodingKey {
        case selectedWord = "selected_word"
        case confidence
        case reasonCode = "reason_code"
    }
}
