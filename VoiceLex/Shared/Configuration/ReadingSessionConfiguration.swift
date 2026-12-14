import Foundation

nonisolated struct ReadingSessionConfiguration: Sendable, Equatable {
    var settledDisplayMilliseconds: Int
    var finalTranscriptFallbackMilliseconds: Int
    var ordinaryFinalResultGraceMilliseconds: Int
    var maximumTranscriptHistoryCount: Int

    init(
        settledDisplayMilliseconds: Int,
        finalTranscriptFallbackMilliseconds: Int? = nil,
        maximumTranscriptHistoryCount: Int = 100,
        ordinaryFinalResultGraceMilliseconds: Int = 750
    ) {
        self.settledDisplayMilliseconds = settledDisplayMilliseconds
        self.finalTranscriptFallbackMilliseconds = finalTranscriptFallbackMilliseconds
            ?? settledDisplayMilliseconds
        self.maximumTranscriptHistoryCount = max(1, maximumTranscriptHistoryCount)
        self.ordinaryFinalResultGraceMilliseconds = ordinaryFinalResultGraceMilliseconds
    }

    static let `default` = ReadingSessionConfiguration(
        settledDisplayMilliseconds: 30_000,
        finalTranscriptFallbackMilliseconds: 30_000,
        maximumTranscriptHistoryCount: 100
    )
}
