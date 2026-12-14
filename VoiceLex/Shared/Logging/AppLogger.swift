import Foundation
import os

/// Explicitly `nonisolated` because this project defaults new types to @MainActor
/// (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`), but loggers must be callable from
/// actor-isolated infrastructure code (audio/speech) without hopping to the main actor.
nonisolated enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "VoiceLex"

    nonisolated static let audio = Logger(subsystem: subsystem, category: "audio")
    nonisolated static let speech = Logger(subsystem: subsystem, category: "speech")
    nonisolated static let session = Logger(subsystem: subsystem, category: "session")
    nonisolated static let ai = Logger(subsystem: subsystem, category: "ai")
}
