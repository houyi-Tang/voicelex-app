public struct SpellingParser: Sendable {
    private let homophones: LetterHomophoneTable

    public init(homophones: LetterHomophoneTable = LetterHomophoneTable()) {
        self.homophones = homophones
    }

    public func parseTokens(_ tokens: [String]) -> [Character]? {
        var letters: [Character] = []
        var index = tokens.startIndex

        while index < tokens.endIndex {
            let token = tokens[index]

            if token == "double" {
                let nextIndex = tokens.index(after: index)
                guard nextIndex < tokens.endIndex,
                      let letter = homophones.letter(for: tokens[nextIndex]) else {
                    return nil
                }

                if letter == "u" {
                    letters.append("w")
                } else {
                    letters.append(letter)
                    letters.append(letter)
                }

                index = tokens.index(after: nextIndex)
                continue
            }

            guard let letter = homophones.letter(for: token) else {
                return nil
            }

            letters.append(letter)
            index = tokens.index(after: index)
        }

        return letters.isEmpty ? nil : letters
    }
}
