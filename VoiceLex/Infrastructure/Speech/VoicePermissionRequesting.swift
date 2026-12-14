nonisolated protocol VoicePermissionRequesting: Sendable {
    func requestPermissions() async throws(AppError)
}
