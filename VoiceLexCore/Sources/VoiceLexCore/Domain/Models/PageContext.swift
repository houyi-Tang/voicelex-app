import Foundation

public struct PageContext: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let imageReference: String?
    public let rawText: String
    public let normalizedText: String
    public let lines: [OCRLine]
    public let tokens: [PageToken]
    public let sentences: [PageSentence]

    public init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        imageReference: String? = nil,
        rawText: String,
        normalizedText: String,
        lines: [OCRLine],
        tokens: [PageToken],
        sentences: [PageSentence]
    ) {
        self.id = id
        self.createdAt = createdAt
        self.imageReference = imageReference
        self.rawText = rawText
        self.normalizedText = normalizedText
        self.lines = lines
        self.tokens = tokens
        self.sentences = sentences
    }

    public var uniqueWords: [String] {
        var seen: Set<String> = []
        return tokens.compactMap { token in
            seen.insert(token.normalizedText).inserted ? token.normalizedText : nil
        }
    }

    public func sentences(containing word: String) -> [PageSentence] {
        let normalizedWord = word.lowercased()
        let indices = Set(tokens.compactMap { token in
            token.normalizedText == normalizedWord ? token.sentenceIndex : nil
        })
        return sentences.enumerated().compactMap { index, sentence in
            indices.contains(index) ? sentence : nil
        }
    }
}
