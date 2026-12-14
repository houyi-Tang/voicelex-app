import Foundation

nonisolated protocol SpeechAssetPreparing: Sendable {
    func prepare(locale: Locale) async throws
    func isReady(for locale: Locale) async -> Bool
}
