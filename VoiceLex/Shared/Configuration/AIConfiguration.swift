import Foundation

struct AIConfiguration: Sendable {
    let baseURL: URL
    let model: String
    let requestTimeout: TimeInterval
    let resourceTimeout: TimeInterval
    let retryDelay: Duration
    let maximumResponseBytes: Int
    let defaultDailyRequestLimit: Int
    let dailyRequestLimitRange: ClosedRange<Int>
    let automaticRescueCooldown: TimeInterval
    let aiEscalationThreshold: Double
    let maximumContextCharacters: Int
    let maximumChatCompletionTokens: Int

    static let `default` = AIConfiguration(
        baseURL: URL(string: "https://api.openai.com/v1")!,
        model: "gpt-5.6-luna",
        requestTimeout: 15,
        resourceTimeout: 20,
        retryDelay: .milliseconds(250),
        maximumResponseBytes: 512 * 1024,
        defaultDailyRequestLimit: 10,
        dailyRequestLimitRange: 1...999,
        automaticRescueCooldown: 10,
        aiEscalationThreshold: 0.65,
        maximumContextCharacters: 500,
        maximumChatCompletionTokens: 256
    )

    func clampedDailyRequestLimit(_ value: Int) -> Int {
        min(max(value, dailyRequestLimitRange.lowerBound), dailyRequestLimitRange.upperBound)
    }
}
