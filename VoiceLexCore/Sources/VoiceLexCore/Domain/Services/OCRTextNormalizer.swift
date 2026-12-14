import Foundation

public struct OCRTextNormalizer: Sendable {
    private static let wordRegex = try? NSRegularExpression(
        pattern: #"[A-Za-z]+(?:['-][A-Za-z]+)*"#
    )

    private struct TokenDraft {
        var text: String
        var sourceLineIndices: [Int]
        var boundingBoxes: [OCRBoundingBox]
    }

    public init() {}

    public func pageContext(
        from lines: [OCRLine],
        createdAt: Date = Date()
    ) -> PageContext {
        let rawText = lines.map(\.text).joined(separator: "\n")
        let retainedLines = lines.enumerated().filter { !isPageNumber($0.element.text) }
        let normalizedLines = retainedLines.map { index, line in
            (index: index, line: line, text: normalizeTypography(line.text))
        }
        let normalizedText = joinLines(normalizedLines.map(\.text))
        let sentenceTexts = splitSentences(normalizedText)
        let tokenDrafts = tokenDrafts(from: normalizedLines)
        let tokenSentenceIndices = sentenceIndices(for: tokenDrafts, sentences: sentenceTexts)
        let tokens = zip(tokenDrafts, tokenSentenceIndices).map { draft, sentenceIndex in
            PageToken(
                text: draft.text,
                normalizedText: draft.text.lowercased(),
                sourceLineIndices: draft.sourceLineIndices,
                boundingBoxes: draft.boundingBoxes,
                sentenceIndex: sentenceIndex
            )
        }
        let sentences = sentenceTexts.enumerated().map { index, text in
            PageSentence(
                text: text,
                normalizedText: text.lowercased(),
                tokenIndices: tokens.indices.filter { tokens[$0].sentenceIndex == index }
            )
        }

        return PageContext(
            createdAt: createdAt,
            imageReference: nil,
            rawText: rawText,
            normalizedText: normalizedText,
            lines: lines,
            tokens: tokens,
            sentences: sentences
        )
    }

    private func normalizeTypography(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\u{2018}", with: "'")
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .replacingOccurrences(of: "\u{201C}", with: "\"")
            .replacingOccurrences(of: "\u{201D}", with: "\"")
            .replacingOccurrences(of: "\u{2013}", with: " - ")
            .replacingOccurrences(of: "\u{2014}", with: " - ")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    private func joinLines(_ lines: [String]) -> String {
        var result = ""
        var previousLine: String?

        for line in lines where !line.isEmpty {
            if let previousLine, shouldMergeAcrossLineBreak(previousLine, line) {
                result.removeLast()
                result.append(line)
            } else {
                if !result.isEmpty { result.append(" ") }
                result.append(line)
            }
            previousLine = line
        }
        return result
    }

    private func tokenDrafts(
        from lines: [(index: Int, line: OCRLine, text: String)]
    ) -> [TokenDraft] {
        var drafts: [TokenDraft] = []
        var previousLine: String?

        for item in lines where !item.text.isEmpty {
            var words = words(in: item.text)
            if let previousLine,
               shouldMergeAcrossLineBreak(previousLine, item.text),
               !drafts.isEmpty,
               let first = words.first {
                drafts[drafts.count - 1].text.append(first)
                drafts[drafts.count - 1].sourceLineIndices.append(item.index)
                drafts[drafts.count - 1].boundingBoxes.append(item.line.boundingBox)
                words.removeFirst()
            }

            drafts.append(contentsOf: words.map { word in
                TokenDraft(
                    text: word,
                    sourceLineIndices: [item.index],
                    boundingBoxes: [item.line.boundingBox]
                )
            })
            previousLine = item.text
        }
        return drafts
    }

    private func words(in text: String) -> [String] {
        guard let regex = Self.wordRegex else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap { match in
            Range(match.range, in: text).map { String(text[$0]) }
        }
    }

    private func shouldMergeAcrossLineBreak(_ previousLine: String, _ nextLine: String) -> Bool {
        guard previousLine.last == "-", nextLine.first?.isLetter == true else {
            return false
        }

        let hyphenIndex = previousLine.index(before: previousLine.endIndex)
        guard hyphenIndex > previousLine.startIndex else { return false }
        return previousLine[previousLine.index(before: hyphenIndex)].isLetter
    }

    private func splitSentences(_ text: String) -> [String] {
        var sentences: [String] = []
        var start = text.startIndex

        for index in text.indices where ".!?".contains(text[index]) {
            let end = text.index(after: index)
            let sentence = text[start..<end].trimmingCharacters(in: .whitespaces)
            if !sentence.isEmpty { sentences.append(sentence) }
            start = end
        }

        let remainder = text[start...].trimmingCharacters(in: .whitespaces)
        if !remainder.isEmpty { sentences.append(remainder) }
        return sentences
    }

    private func sentenceIndices(for drafts: [TokenDraft], sentences: [String]) -> [Int] {
        let counts = sentences.map { words(in: $0).count }
        var sentenceIndex = 0
        var tokensInSentence = 0

        return drafts.map { _ in
            while sentenceIndex < counts.count - 1, tokensInSentence >= counts[sentenceIndex] {
                sentenceIndex += 1
                tokensInSentence = 0
            }
            defer { tokensInSentence += 1 }
            return sentenceIndex
        }
    }

    private func isPageNumber(_ text: String) -> Bool {
        // Phase 0 heuristic: this also removes standalone years such as "1984". Revisit once
        // page layout supplies enough context to distinguish page numbers from text content.
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 4 else { return false }
        return trimmed.allSatisfy(\.isNumber)
    }
}
