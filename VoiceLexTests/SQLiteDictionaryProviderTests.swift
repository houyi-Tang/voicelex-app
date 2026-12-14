import Foundation
import SQLite3
import VoiceLexCore
import XCTest
@testable import VoiceLex

@MainActor
final class SQLiteDictionaryProviderTests: XCTestCase {
    func testBundledDatabaseHasExpectedMetadataAndSize() throws {
        let url = try bundledDatabaseURL()
        let connection = try SQLiteDictionaryConnection(readOnlyURL: url)
        var metadata: [String: String] = [:]

        try connection.rows("SELECT key, value FROM metadata") { statement in
            metadata[connection.text(statement, column: 0)] = connection.text(
                statement,
                column: 1
            )
        }

        XCTAssertEqual(metadata["source_edition"], "2025.11.23")
        XCTAssertEqual(metadata["imported_headwords"], "24772")
        XCTAssertEqual(metadata["imported_senses"], "30341")
        XCTAssertEqual(metadata["imported_forms"], "20417")
        XCTAssertEqual(metadata["sense_ordering"], "common-parts-before-proper-noun-stable")
        XCTAssertEqual(metadata["content_license"], "Creative Commons Attribution-ShareAlike 3.0 Unported")
        let byteCount = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        XCTAssertNotNil(byteCount)
        XCTAssertLessThan(byteCount ?? .max, 10 * 1_024 * 1_024)
    }

    func testExactLookupIsCaseInsensitiveAndPreservesOrderedSenses() async throws {
        let provider = SQLiteDictionaryProvider.bundled()

        let lookupResult = try await provider.lookup("CorRiDor")
        let entry = try XCTUnwrap(lookupResult)

        XCTAssertEqual(entry.headword, "corridor")
        XCTAssertEqual(
            entry.senses.map(\.chineseGloss),
            ["甬道", "走廊"]
        )
        XCTAssertFalse(entry.pronunciations.isEmpty)
    }

    /// Task 39: the bundled source stores `abalone` as 鮑魚 and `abacus` as 算盘；算盤.
    func testChineseGlossesAreDisplayedInSimplifiedScript() async throws {
        let provider = SQLiteDictionaryProvider.bundled()

        let abaloneResult = try await provider.lookup("abalone")
        let abalone = try XCTUnwrap(abaloneResult)
        XCTAssertTrue(abalone.senses.map(\.chineseGloss).contains("鲍鱼"))
        XCTAssertFalse(abalone.senses.map(\.chineseGloss).contains("鮑魚"))

        let abacusResult = try await provider.lookup("abacus")
        let abacus = try XCTUnwrap(abacusResult)
        XCTAssertTrue(abacus.senses.map(\.chineseGloss).contains("算盘"))
        XCTAssertFalse(abacus.senses.contains { $0.chineseGloss.contains("算盤") })
    }

    func testCommonSenseOrderingDeprioritizesProperNounWithoutDroppingIt() async throws {
        let provider = SQLiteDictionaryProvider.bundled()

        let lookupResult = try await provider.lookup("Set")
        let entry = try XCTUnwrap(lookupResult)
        let firstProperNounIndex = try XCTUnwrap(
            entry.senses.firstIndex { $0.partOfSpeech == "proper noun" }
        )

        XCTAssertEqual(entry.senses.count, 17)
        XCTAssertEqual(entry.senses.first?.partOfSpeech, "adjective")
        XCTAssertEqual(entry.senses.first?.englishGloss, "Ready, prepared.")
        XCTAssertTrue(
            entry.senses[..<firstProperNounIndex].allSatisfy {
                $0.partOfSpeech != "proper noun"
            }
        )
        XCTAssertTrue(
            entry.senses[firstProperNounIndex...].allSatisfy {
                $0.partOfSpeech == "proper noun"
            }
        )
        XCTAssertTrue(
            entry.senses.contains {
                $0.partOfSpeech == "proper noun" && $0.chineseGloss == "赛特"
            }
        )
    }

    func testRegularAndIrregularFormsResolveToTheirLemma() async throws {
        let provider = SQLiteDictionaryProvider.bundled()

        let regularResult = try await provider.lookup("corridors")
        let irregularVerbResult = try await provider.lookup("gave")
        let irregularNounResult = try await provider.lookup("teeth")
        let regular = try XCTUnwrap(regularResult)
        let irregularVerb = try XCTUnwrap(irregularVerbResult)
        let irregularNoun = try XCTUnwrap(irregularNounResult)

        XCTAssertEqual(regular.headword, "corridor")
        XCTAssertEqual(irregularVerb.headword, "give")
        XCTAssertEqual(irregularNoun.headword, "tooth")
    }

    func testExactHeadwordWinsOverGeneratedFormCollision() async throws {
        let provider = SQLiteDictionaryProvider.bundled()

        let lookupResult = try await provider.lookup("running")
        let entry = try XCTUnwrap(lookupResult)

        XCTAssertEqual(entry.headword, "running")
        XCTAssertEqual(entry.senses.first?.partOfSpeech, "noun")
    }

    func testPrefixSearchHonorsPrefixAndLimit() async {
        let provider = SQLiteDictionaryProvider.bundled()

        let results = await provider.search(prefix: "mel", limit: 10)

        XCTAssertEqual(results.count, 10)
        XCTAssertTrue(
            results.allSatisfy {
                $0.headword.lowercased().hasPrefix("mel")
                    && !$0.senses.isEmpty
            }
        )
    }

    func testBundledDictionarySupportsCandidateResolverEditDistanceLookup() async throws {
        let resolver = CandidateResolver(dictionary: SQLiteDictionaryProvider.bundled())
        let input = CandidateResolutionInput(
            transcript: "corridore",
            speechConfidence: 0.45,
            intent: .spokenWord("corridore"),
            mode: .word
        )

        let candidates = try await resolver.rankedCandidates(for: input)

        XCTAssertTrue(
            candidates.contains {
                $0.normalizedWord == "corridor" && $0.source == .editDistance
            }
        )
    }

    func testFrequencyRankIsLoadedWhenPresent() async throws {
        let url = try mutableDatabaseCopy()
        defer { try? FileManager.default.removeItem(at: url) }
        try execute(
            "UPDATE entries SET frequency_rank = 42 WHERE normalized_headword = 'corridor'",
            at: url
        )
        let provider = SQLiteDictionaryProvider(databaseURL: url)

        let lookupResult = try await provider.lookup("corridor")
        let entry = try XCTUnwrap(lookupResult)

        XCTAssertEqual(entry.frequencyRank, 42)
    }

    func testMissingResourceThrowsTypedError() async {
        let provider = SQLiteDictionaryProvider(databaseURL: nil)

        await assertLookupError(provider, equals: .resourceMissing)
    }

    func testNonSQLiteResourceThrowsCorruptError() async throws {
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("not a SQLite database".utf8).write(to: url)
        let provider = SQLiteDictionaryProvider(databaseURL: url)

        await assertLookupError(provider, equals: .corrupt)
    }

    func testUnsupportedSchemaThrowsTypedError() async throws {
        let url = try mutableDatabaseCopy()
        defer { try? FileManager.default.removeItem(at: url) }
        try execute("PRAGMA user_version = 2", at: url)
        let provider = SQLiteDictionaryProvider(databaseURL: url)

        await assertLookupError(
            provider,
            equals: .unsupportedSchema(expected: 1, actual: 2)
        )
    }

    func testLargeDatabaseStartupAndLookupPerformance() async throws {
        let clock = ContinuousClock()
        let provider = SQLiteDictionaryProvider.bundled()

        let startupStart = clock.now
        try await provider.validate()
        let startupDuration = startupStart.duration(to: clock.now)

        let lookupStart = clock.now
        for word in ["corridor", "melancholy", "brilliant", "delicate", "teeth"] {
            for _ in 0..<40 {
                _ = try await provider.lookup(word)
            }
        }
        let lookupDuration = lookupStart.duration(to: clock.now)

        let prefixStart = clock.now
        for _ in 0..<25 {
            _ = await provider.search(prefix: "pre", limit: 20)
        }
        let prefixDuration = prefixStart.duration(to: clock.now)

        XCTAssertLessThan(startupDuration, .seconds(1))
        XCTAssertLessThan(lookupDuration, .seconds(2))
        XCTAssertLessThan(prefixDuration, .seconds(2))
    }

    func testLargeDatabaseReadOnlyConnectionMemoryMetric() throws {
        let url = try bundledDatabaseURL()
        let options = XCTMeasureOptions()
        options.iterationCount = 5

        measure(metrics: [XCTMemoryMetric()], options: options) {
            autoreleasepool {
                let connection = try? SQLiteDictionaryConnection(readOnlyURL: url)
                var matchedEntryCount = 0
                try? connection?.rows(
                    """
                    SELECT id
                    FROM entries
                    WHERE normalized_headword >= 'pre'
                      AND normalized_headword < 'pre\u{10FFFF}'
                    LIMIT 100
                    """
                ) { _ in
                    matchedEntryCount += 1
                }
                XCTAssertGreaterThan(matchedEntryCount, 0)
            }
        }
    }

    private func assertLookupError(
        _ provider: SQLiteDictionaryProvider,
        equals expected: DictionaryDatabaseError
    ) async {
        do {
            _ = try await provider.lookup("corridor")
            XCTFail("Expected \(expected)")
        } catch let error as DictionaryDatabaseError {
            XCTAssertEqual(error, expected)
        } catch {
            XCTFail("Expected DictionaryDatabaseError, got \(error)")
        }
    }

    private func bundledDatabaseURL() throws -> URL {
        try XCTUnwrap(DictionaryResource.databaseURL())
    }

    private func mutableDatabaseCopy() throws -> URL {
        let destination = temporaryURL()
        try FileManager.default.copyItem(
            at: bundledDatabaseURL(),
            to: destination
        )
        return destination
    }

    private func temporaryURL() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension("sqlite3")
    }

    private func execute(_ sql: String, at url: URL) throws {
        var database: OpaquePointer?
        let openResult = sqlite3_open_v2(
            url.path,
            &database,
            SQLITE_OPEN_READWRITE,
            nil
        )
        XCTAssertEqual(openResult, SQLITE_OK)
        guard let database else {
            throw DictionaryDatabaseError.cannotOpen(openResult)
        }
        defer { sqlite3_close_v2(database) }

        let result = sqlite3_exec(database, sql, nil, nil, nil)
        XCTAssertEqual(result, SQLITE_OK)
        if result != SQLITE_OK {
            throw DictionaryDatabaseError.queryFailed(result)
        }
    }
}
