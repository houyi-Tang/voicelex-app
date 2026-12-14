import Foundation
import VoiceLexCore

nonisolated enum AIProviderResponseInspector {
    static func availableModelIDs(in data: Data) -> Set<String>? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let models = object["data"] as? [[String: Any]] else {
            return nil
        }
        return Set(models.compactMap { $0["id"] as? String })
    }

    static func indicatesUnavailableModel(
        in data: Data,
        provider: AIProvider
    ) -> Bool {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return false
        }
        let error = (object["error"] as? [String: Any]) ?? object
        let identifiers = [error["code"], error["type"]]
            .compactMap { $0 as? String }
            .map(normalizedIdentifier)

        let modelIdentifiers: Set<String> = [
            "invalidmodel",
            "modeldoesnotexist",
            "modelnotfound",
            "modelnotsupported",
            "modelunavailable"
        ]
        if identifiers.contains(where: modelIdentifiers.contains) {
            return true
        }

        if provider == .kimi, identifiers.contains("resourcenotfounderror") {
            return true
        }

        guard let message = error["message"] as? String else { return false }
        let normalizedMessage = message.lowercased()
        return normalizedMessage.contains("model")
            && (
                normalizedMessage.contains("not found")
                    || normalizedMessage.contains("does not exist")
                    || normalizedMessage.contains("not available")
                    || normalizedMessage.contains("unsupported")
            )
    }

    private static func normalizedIdentifier(_ value: String) -> String {
        value
            .lowercased()
            .filter(\.isLetter)
    }
}
