public struct CandidateSelectionParser: Sendable {
    private static let englishOrdinals: [String: Int] = [
        "first": 0,
        "1st": 0,
        "1": 0,
        "second": 1,
        "2nd": 1,
        "2": 1,
        "third": 2,
        "3rd": 2,
        "3": 2,
        "fourth": 3,
        "4th": 3,
        "4": 3,
        "fifth": 4,
        "5th": 4,
        "5": 4,
        "sixth": 5,
        "6th": 5,
        "6": 5,
        "seventh": 6,
        "7th": 6,
        "7": 6,
        "eighth": 7,
        "8th": 7,
        "8": 7,
        "ninth": 8,
        "9th": 8,
        "9": 8,
        "tenth": 9,
        "10th": 9,
        "10": 9
    ]
    private static let englishVerbs = ["choose", "select", "pick", "want"]
    private static let englishNouns = ["one", "option", "candidate"]
    private static let chineseOrdinals: [String: Int] = [
        "一": 0,
        "1": 0,
        "二": 1,
        "两": 1,
        "兩": 1,
        "2": 1,
        "三": 2,
        "3": 2,
        "四": 3,
        "4": 3,
        "五": 4,
        "5": 4,
        "六": 5,
        "6": 5,
        "七": 6,
        "7": 6,
        "八": 7,
        "8": 7,
        "九": 8,
        "9": 8,
        "十": 9,
        "10": 9
    ]
    private static let chinesePrefixes = [
        "请选择", "請選擇", "我选择", "我選擇", "选择", "選擇",
        "我选", "我選", "我要", "选", "選"
    ]
    private static let chineseSuffixes = [
        "个候选词", "個候選詞",
        "个候选", "個候選", "个选项", "個選項",
        "候选词", "候選詞", "候选", "候選", "选项", "選項",
        "个词", "個詞", "项", "項", "个", "個", "词", "詞"
    ]

    private let normalizer: TranscriptNormalizer

    public init(normalizer: TranscriptNormalizer = TranscriptNormalizer()) {
        self.normalizer = normalizer
    }

    /// Returns a zero-based candidate index when the whole utterance is a selection command.
    public func parse(_ transcript: String) -> Int? {
        let normalized = normalizer.normalize(transcript)
        guard !normalized.isEmpty else { return nil }

        return parseEnglish(normalized) ?? parseChinese(normalized)
    }

    private func parseEnglish(_ normalized: String) -> Int? {
        var tokens = normalized.split(separator: " ").map(String.init)

        if tokens.first == "please" {
            tokens.removeFirst()
        }
        if tokens.last == "please" {
            tokens.removeLast()
        }
        if tokens.first == "i",
           tokens.dropFirst().first.map(Self.englishVerbs.contains) == true {
            tokens.removeFirst()
        }
        if let first = tokens.first, Self.englishVerbs.contains(first) {
            tokens.removeFirst()
        }
        if tokens.first == "the" {
            tokens.removeFirst()
        }

        guard let ordinal = tokens.first,
              let index = Self.englishOrdinals[ordinal] else {
            return nil
        }
        tokens.removeFirst()

        if let noun = tokens.first, Self.englishNouns.contains(noun) {
            tokens.removeFirst()
        }

        return tokens.isEmpty ? index : nil
    }

    private func parseChinese(_ normalized: String) -> Int? {
        var command = String(normalized.filter { !$0.isWhitespace })

        if let prefix = Self.chinesePrefixes.first(where: { command.hasPrefix($0) }) {
            command.removeFirst(prefix.count)
        }
        guard command.first == "第" else { return nil }
        command.removeFirst()

        if let suffix = Self.chineseSuffixes.first(where: { command.hasSuffix($0) }) {
            command.removeLast(suffix.count)
        }

        return Self.chineseOrdinals[command]
    }
}
