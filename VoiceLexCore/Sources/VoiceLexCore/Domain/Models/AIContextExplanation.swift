import Foundation

public struct AIContextExplanation: Codable, Equatable, Sendable {
    public let word: String
    public let partOfSpeech: String
    public let explanation: String
    public let note: String?

    public init(
        word: String,
        partOfSpeech: String,
        explanation: String,
        note: String? = nil
    ) throws {
        let trimmedWord = word.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPartOfSpeech = partOfSpeech.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedExplanation = explanation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedWord.isEmpty,
              !trimmedPartOfSpeech.isEmpty,
              !trimmedExplanation.isEmpty else {
            throw AIServiceError.malformedResponse
        }
        self.word = trimmedWord
        self.partOfSpeech = trimmedPartOfSpeech
        self.explanation = trimmedExplanation
        self.note = note?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            word: container.decode(String.self, forKey: .word),
            partOfSpeech: container.decode(String.self, forKey: .partOfSpeech),
            explanation: container.decode(String.self, forKey: .explanation),
            note: container.decodeIfPresent(String.self, forKey: .note)
        )
    }

    enum CodingKeys: String, CodingKey {
        case word
        case partOfSpeech = "part_of_speech"
        case explanation
        case note
    }
}
