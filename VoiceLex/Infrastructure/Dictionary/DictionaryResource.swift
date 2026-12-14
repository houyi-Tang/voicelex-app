import Foundation

nonisolated enum DictionaryResource {
    static let databaseName = "VoiceLexDictionary"
    static let databaseExtension = "sqlite3"
    static let licenseName = "DictionaryLicense"
    static let licenseExtension = "txt"

    static func databaseURL(in bundle: Bundle = .main) -> URL? {
        resourceURL(
            name: databaseName,
            extension: databaseExtension,
            bundle: bundle
        )
    }

    static func licenseURL(in bundle: Bundle = .main) -> URL? {
        resourceURL(
            name: licenseName,
            extension: licenseExtension,
            bundle: bundle
        )
    }

    private static func resourceURL(
        name: String,
        extension fileExtension: String,
        bundle: Bundle
    ) -> URL? {
        bundle.url(forResource: name, withExtension: fileExtension)
            ?? bundle.url(
                forResource: name,
                withExtension: fileExtension,
                subdirectory: "Resources"
            )
    }
}
