/// In-memory `DictionaryProviding` backed by `StubDictionaryData`. Stands in for the real
/// SQLite/GRDB-backed dictionary (PRD §6.7.1) until word-list licensing is settled.
public actor StubDictionaryProvider: DictionaryProviding {
    /// Keyed by normalized headword AND every normalized entry in `forms`, both resolving to
    /// the owning entry (PRD §6.7: the dictionary must answer for word forms — "relentlessly"
    /// must resolve to the "relentless" entry, not score as out-of-dictionary).
    ///
    /// Collision policy, deterministic in `entries` array order: headwords always win over
    /// forms (a form that duplicates another entry's headword is ignored), and among
    /// colliding forms the earliest entry wins.
    private let entriesByWord: [String: DictionaryEntry]
    private let headwordKeys: Set<String>

    public init(entries: [DictionaryEntry] = StubDictionaryData.entries) {
        var index: [String: DictionaryEntry] = [:]
        var headwords: Set<String> = []

        for entry in entries {
            let key = entry.headword.lowercased()
            index[key] = entry
            headwords.insert(key)
        }
        for entry in entries {
            for form in entry.forms {
                let key = form.lowercased()
                guard !headwords.contains(key), index[key] == nil else { continue }
                index[key] = entry
            }
        }

        entriesByWord = index
        headwordKeys = headwords
    }

    public func contains(_ word: String) async -> Bool {
        entriesByWord[word.lowercased()] != nil
    }

    public func lookup(_ word: String) async throws -> DictionaryEntry? {
        entriesByWord[word.lowercased()]
    }

    public func search(prefix: String, limit: Int) async -> [DictionaryEntry] {
        guard !prefix.isEmpty, limit > 0 else { return [] }
        let lowerPrefix = prefix.lowercased()

        // Search over headwords only — forms resolve on lookup but shouldn't produce
        // duplicate entries in prefix results.
        return headwordKeys
            .filter { $0.hasPrefix(lowerPrefix) }
            .compactMap { entriesByWord[$0] }
            .sorted { $0.headword < $1.headword }
            .prefix(limit)
            .map { $0 }
    }
}
