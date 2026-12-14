import Foundation

public struct TranscriptNormalizer: Sendable {
    public init() {}

    public func normalize(_ transcript: String) -> String {
        var normalized = transcript.lowercased()

        for apostrophe in ["\u{2018}", "\u{2019}", "\u{201B}", "\u{02BC}", "`"] {
            normalized = normalized.replacingOccurrences(of: apostrophe, with: "'")
        }

        let separators = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "'")).inverted
        let scalars = normalized.unicodeScalars.map { scalar in
            separators.contains(scalar) ? " " : String(scalar)
        }

        return scalars
            .joined()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}
