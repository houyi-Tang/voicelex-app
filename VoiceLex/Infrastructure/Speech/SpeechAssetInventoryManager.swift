import Foundation
import os
import Speech

/// Owns the app-wide `AssetInventory` reservation independently of short-lived analyzers.
/// VoiceLex currently uses one locale, so retaining that single reservation for the process
/// avoids churn; changing locale releases the previous reservation before acquiring the next.
///
/// The iOS 26 SDK exposes only an opaque system-managed `AssetInstallationRequest` with
/// `downloadAndInstall()`. It exposes no model URL, data, import, or app-bundle API, so these
/// assets cannot be shipped inside VoiceLex's IPA.
actor SpeechAssetInventoryManager: SpeechAssetPreparing {
    typealias InstallationOperation = @Sendable (SpeechTranscriber, Locale) async throws -> Void

    nonisolated static let shared = SpeechAssetInventoryManager()

    private let installationOperation: InstallationOperation?
    private var readyLocale: Locale?
    private var reservedLocale: Locale?
    private var activePreparation: (
        id: UUID,
        localeIdentifier: String,
        task: Task<Void, Error>
    )?

    init(installationOperation: InstallationOperation? = nil) {
        self.installationOperation = installationOperation
    }

    func prepare(locale: Locale) async throws {
        guard SpeechTranscriber.isAvailable else {
            throw AppError.speechRecognizerUnavailable
        }

        let resolvedLocale = await SpeechTranscriber.supportedLocale(equivalentTo: locale) ?? locale
        let transcriber = SpeechTranscriber(
            locale: resolvedLocale,
            preset: .progressiveTranscription
        )
        try await ensureAssets(for: transcriber, locale: resolvedLocale)
    }

    func isReady(for locale: Locale) async -> Bool {
        let resolvedLocale = await SpeechTranscriber.supportedLocale(equivalentTo: locale) ?? locale
        return readyLocale?.identifier == resolvedLocale.identifier
    }

    func ensureAssets(
        for transcriber: SpeechTranscriber,
        locale: Locale
    ) async throws {
        if readyLocale?.identifier == locale.identifier {
            AppLogger.speech.debug(
                "Reusing installed and reserved speech assets for \(locale.identifier, privacy: .public)"
            )
            return
        }

        if let activePreparation {
            AppLogger.speech.info(
                "Joining in-flight speech asset preparation for \(activePreparation.localeIdentifier, privacy: .public)"
            )
            do {
                try await activePreparation.task.value
            } catch {
                clearActivePreparation(matching: activePreparation.id)
                if activePreparation.localeIdentifier == locale.identifier {
                    throw error
                }
            }
            clearActivePreparation(matching: activePreparation.id)

            if readyLocale?.identifier == locale.identifier {
                return
            }
            try await ensureAssets(for: transcriber, locale: locale)
            return
        }

        let preparationID = UUID()
        let task = Task {
            if let installationOperation = self.installationOperation {
                try await installationOperation(transcriber, locale)
                self.readyLocale = locale
            } else {
                try await self.installAndReserveAssets(for: transcriber, locale: locale)
            }
        }
        activePreparation = (
            id: preparationID,
            localeIdentifier: locale.identifier,
            task: task
        )

        do {
            try await task.value
            clearActivePreparation(matching: preparationID)
        } catch {
            clearActivePreparation(matching: preparationID)
            throw error
        }
    }

    private func installAndReserveAssets(
        for transcriber: SpeechTranscriber,
        locale: Locale
    ) async throws {
        if let reservedLocale, reservedLocale.identifier != locale.identifier {
            let released = await AssetInventory.release(reservedLocale: reservedLocale)
            AppLogger.speech.info(
                "Released prior speech asset reservation for \(reservedLocale.identifier, privacy: .public): \(released, privacy: .public)"
            )
            self.reservedLocale = nil
            readyLocale = nil
        }

        do {
            let initialStatus = await AssetInventory.status(forModules: [transcriber])
            AppLogger.speech.info(
                "Speech asset status for \(locale.identifier, privacy: .public): \(Self.name(for: initialStatus), privacy: .public)"
            )

            if initialStatus != .installed {
                guard let request = try await AssetInventory.assetInstallationRequest(
                    supporting: [transcriber]
                ) else {
                    throw AppError.speechModelPreparationFailed(
                        "No installation request was available while status was \(Self.name(for: initialStatus))."
                    )
                }
                AppLogger.speech.info(
                    "Downloading speech model once for \(locale.identifier, privacy: .public)"
                )
                try await request.downloadAndInstall()
            }

            let finalStatus = await AssetInventory.status(forModules: [transcriber])
            guard finalStatus == .installed else {
                throw AppError.speechModelPreparationFailed(
                    "Model installation returned with status \(Self.name(for: finalStatus))."
                )
            }

            let reservationsBefore = await AssetInventory.reservedLocales
            let newlyReserved = try await AssetInventory.reserve(locale: locale)
            reservedLocale = locale
            readyLocale = locale
            AppLogger.speech.info(
                "Speech assets ready for \(locale.identifier, privacy: .public); newly reserved: \(newlyReserved, privacy: .public); reservations before: \(reservationsBefore.count, privacy: .public)/\(AssetInventory.maximumReservedLocales, privacy: .public)"
            )
        } catch let error as AppError {
            throw error
        } catch {
            AppLogger.speech.error(
                "Speech asset preparation failed for \(locale.identifier, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            throw AppError.speechModelPreparationFailed(String(describing: error))
        }
    }

    private func clearActivePreparation(matching id: UUID) {
        guard activePreparation?.id == id else { return }
        activePreparation = nil
    }

    nonisolated private static func name(for status: AssetInventory.Status) -> String {
        switch status {
        case .unsupported: "unsupported"
        case .supported: "supported"
        case .downloading: "downloading"
        case .installed: "installed"
        @unknown default: "unknown"
        }
    }
}
