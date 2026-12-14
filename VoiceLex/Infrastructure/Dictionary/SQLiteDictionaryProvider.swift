import Foundation
import VoiceLexCore

actor SQLiteDictionaryProvider: DictionaryProviding {
    static let schemaVersion = 1
    static let applicationID: Int64 = 0x564C5844

    private let databaseURL: URL?
    private var connection: SQLiteDictionaryConnection?
    private var connectionFailure: DictionaryDatabaseError?

    init(databaseURL: URL?) {
        self.databaseURL = databaseURL
    }

    static func bundled(in bundle: Bundle = .main) -> SQLiteDictionaryProvider {
        SQLiteDictionaryProvider(
            databaseURL: DictionaryResource.databaseURL(in: bundle)
        )
    }

    func validate() throws {
        _ = try connectedDatabase()
    }

    func contains(_ word: String) async -> Bool {
        (try? lookupEntry(word)) != nil
    }

    func lookup(_ word: String) async throws -> DictionaryEntry? {
        try lookupEntry(word)
    }

    func search(prefix: String, limit: Int) async -> [DictionaryEntry] {
        guard limit > 0 else { return [] }
        let normalizedPrefix = normalize(prefix)
        guard !normalizedPrefix.isEmpty else { return [] }

        do {
            let database = try connectedDatabase()
            let upperBound = normalizedPrefix + "\u{10FFFF}"
            var entryIDs: [Int64] = []
            try database.rows(
                """
                SELECT id
                FROM entries
                WHERE normalized_headword >= ?
                  AND normalized_headword < ?
                ORDER BY
                    frequency_rank IS NULL,
                    frequency_rank,
                    normalized_headword
                LIMIT ?
                """,
                bindings: [
                    .text(normalizedPrefix),
                    .text(upperBound),
                    .integer(Int64(limit))
                ]
            ) { statement in
                entryIDs.append(database.integer(statement, column: 0))
            }
            return try entryIDs.map { try loadEntry(id: $0, database: database) }
        } catch let error as DictionaryDatabaseError {
            remember(error)
            return []
        } catch {
            remember(.queryFailed(0))
            return []
        }
    }

    private func lookupEntry(_ word: String) throws -> DictionaryEntry? {
        let key = normalize(word)
        let database = try connectedDatabase()
        var entryID: Int64?

        try database.rows(
            """
            SELECT id
            FROM entries
            WHERE normalized_headword = ?
            LIMIT 1
            """,
            bindings: [.text(key)]
        ) { statement in
            entryID = database.integer(statement, column: 0)
        }

        if entryID == nil {
            try database.rows(
                """
                SELECT entry_id
                FROM forms
                WHERE normalized_form = ?
                LIMIT 1
                """,
                bindings: [.text(key)]
            ) { statement in
                entryID = database.integer(statement, column: 0)
            }
        }

        guard let entryID else { return nil }
        return try loadEntry(id: entryID, database: database)
    }

    private func loadEntry(
        id: Int64,
        database: SQLiteDictionaryConnection
    ) throws -> DictionaryEntry {
        var headword = ""
        var normalizedHeadword = ""
        var frequencyRank: Int?
        try database.rows(
            """
            SELECT headword, normalized_headword, frequency_rank
            FROM entries
            WHERE id = ?
            """,
            bindings: [.integer(id)]
        ) { statement in
            headword = database.text(statement, column: 0)
            normalizedHeadword = database.text(statement, column: 1)
            frequencyRank = database.optionalInteger(
                statement,
                column: 2
            ).map(Int.init)
        }

        guard !headword.isEmpty, !normalizedHeadword.isEmpty else {
            throw DictionaryDatabaseError.corrupt
        }

        var pronunciations: [Pronunciation] = []
        try database.rows(
            """
            SELECT ipa
            FROM pronunciations
            WHERE entry_id = ?
            ORDER BY position
            """,
            bindings: [.integer(id)]
        ) { statement in
            pronunciations.append(
                Pronunciation(ipa: database.text(statement, column: 0))
            )
        }

        var senses: [DictionarySense] = []
        try database.rows(
            """
            SELECT part_of_speech, english_gloss, chinese_gloss
            FROM senses
            WHERE entry_id = ?
            ORDER BY position
            """,
            bindings: [.integer(id)]
        ) { statement in
            senses.append(
                DictionarySense(
                    partOfSpeech: database.text(statement, column: 0),
                    englishGloss: database.text(statement, column: 1),
                    // Source data mixes Traditional and Simplified (Task 39).
                    chineseGloss: ChineseGlossNormalizer.simplified(
                        database.text(statement, column: 2)
                    )
                )
            )
        }

        guard !senses.isEmpty else {
            throw DictionaryDatabaseError.corrupt
        }

        var forms: [String] = []
        try database.rows(
            """
            SELECT form
            FROM forms
            WHERE entry_id = ?
            ORDER BY normalized_form
            """,
            bindings: [.integer(id)]
        ) { statement in
            forms.append(database.text(statement, column: 0))
        }

        return DictionaryEntry(
            id: normalizedHeadword,
            headword: headword,
            pronunciations: pronunciations,
            senses: senses,
            forms: forms,
            frequencyRank: frequencyRank
        )
    }

    private func connectedDatabase() throws -> SQLiteDictionaryConnection {
        if let connection {
            return connection
        }
        if let connectionFailure {
            throw connectionFailure
        }
        guard let databaseURL else {
            let error = DictionaryDatabaseError.resourceMissing
            remember(error)
            throw error
        }

        do {
            let openedConnection = try SQLiteDictionaryConnection(
                readOnlyURL: databaseURL
            )
            try validate(openedConnection)
            connection = openedConnection
            return openedConnection
        } catch let error as DictionaryDatabaseError {
            remember(error)
            throw error
        } catch {
            let databaseError = DictionaryDatabaseError.queryFailed(0)
            remember(databaseError)
            throw databaseError
        }
    }

    private func validate(
        _ database: SQLiteDictionaryConnection
    ) throws {
        var applicationID: Int64?
        try database.rows("PRAGMA application_id") { statement in
            applicationID = database.integer(statement, column: 0)
        }
        guard applicationID == Self.applicationID else {
            throw DictionaryDatabaseError.corrupt
        }

        var schemaVersion = 0
        try database.rows("PRAGMA user_version") { statement in
            schemaVersion = Int(database.integer(statement, column: 0))
        }
        guard schemaVersion == Self.schemaVersion else {
            throw DictionaryDatabaseError.unsupportedSchema(
                expected: Self.schemaVersion,
                actual: schemaVersion
            )
        }

        var quickCheck = ""
        try database.rows("PRAGMA quick_check(1)") { statement in
            quickCheck = database.text(statement, column: 0)
        }
        guard quickCheck == "ok" else {
            throw DictionaryDatabaseError.corrupt
        }
    }

    private func normalize(_ word: String) -> String {
        word
            .precomposedStringWithCompatibilityMapping
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .lowercased()
    }

    private func remember(_ error: DictionaryDatabaseError) {
        connectionFailure = error
        connection = nil
    }
}
