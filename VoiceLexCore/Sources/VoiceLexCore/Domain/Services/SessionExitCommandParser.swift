public struct SessionExitCommandParser: Sendable {
    private static let englishCommands: Set<String> = [
        "cancel",
        "never mind",
        "nevermind",
        "next",
        "stop"
    ]
    private static let chineseCommands: Set<String> = [
        "下一个",
        "下一個",
        "取消",
        "算了"
    ]

    private let normalizer: TranscriptNormalizer

    public init(normalizer: TranscriptNormalizer = TranscriptNormalizer()) {
        self.normalizer = normalizer
    }

    public func matches(_ transcript: String) -> Bool {
        let normalized = normalizer.normalize(transcript)
        guard !normalized.isEmpty else { return false }

        if Self.englishCommands.contains(normalized) {
            return true
        }

        let compactCommand = String(normalized.filter { !$0.isWhitespace })
        return Self.chineseCommands.contains(compactCommand)
    }
}
