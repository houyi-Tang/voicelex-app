import Foundation

actor MockSpeechAssetPreparer: SpeechAssetPreparing {
    private(set) var prepareCallCount = 0
    private var ready: Bool
    private var preparationDelay: Duration?
    private var preparationError: AppError?

    init(
        isReady: Bool = false,
        preparationDelay: Duration? = nil,
        preparationError: AppError? = nil
    ) {
        ready = isReady
        self.preparationDelay = preparationDelay
        self.preparationError = preparationError
    }

    func prepare(locale: Locale) async throws {
        prepareCallCount += 1
        if let preparationDelay {
            try await Task.sleep(for: preparationDelay)
        }
        if let preparationError {
            throw preparationError
        }
        ready = true
    }

    func isReady(for locale: Locale) -> Bool {
        ready
    }

    func setReady(_ ready: Bool) {
        self.ready = ready
    }
}
