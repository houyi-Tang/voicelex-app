public struct CommandParser: Sendable {
    private let normalizer: TranscriptNormalizer
    private let spellingParser: SpellingParser

    public init(
        normalizer: TranscriptNormalizer = TranscriptNormalizer(),
        spellingParser: SpellingParser = SpellingParser()
    ) {
        self.normalizer = normalizer
        self.spellingParser = spellingParser
    }

    public func parse(_ transcript: String, mode: InputMode = .auto) -> InputIntent {
        let normalized = normalizer.normalize(transcript)
        let tokens = normalized.split(separator: " ").map(String.init)

        guard !tokens.isEmpty else {
            return .unknown(transcript)
        }

        if isSpellCommand(tokens[0]) {
            return parseSpellingCommand(tokens: Array(tokens.dropFirst()), fallback: normalized)
        }

        if isWordCommand(tokens[0]) {
            return parseWordCommand(tokens: Array(tokens.dropFirst()), fallback: normalized)
        }

        switch mode {
        case .spell:
            return parseSpellingCommand(tokens: tokens, fallback: normalized)
        case .word:
            return normalized.isEmpty ? .unknown(transcript) : .spokenWord(normalized)
        case .auto:
            if shouldTreatAsSpelling(tokens),
               let letters = spellingParser.parseTokens(tokens) {
                return .spelledLetters(letters)
            }

            return tokens.count == 1 ? .spokenWord(tokens[0]) : .unknown(normalized)
        }
    }

    private func parseSpellingCommand(tokens: [String], fallback: String) -> InputIntent {
        guard let letters = spellingParser.parseTokens(tokens) else {
            return .unknown(fallback)
        }

        return .spelledLetters(letters)
    }

    private func parseWordCommand(tokens: [String], fallback: String) -> InputIntent {
        let word = tokens.joined(separator: " ")
        return word.isEmpty ? .unknown(fallback) : .spokenWord(word)
    }

    private func shouldTreatAsSpelling(_ tokens: [String]) -> Bool {
        tokens.contains("double") || tokens.count > 1
    }

    private func isSpellCommand(_ token: String) -> Bool {
        token == "spell" || token == "spelled" || token == "spelling"
    }

    private func isWordCommand(_ token: String) -> Bool {
        token == "word"
    }
}
