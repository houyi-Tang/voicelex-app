import XCTest
@testable import VoiceLexCore

final class StubDictionaryProviderTests: XCTestCase {
    private let provider = StubDictionaryProvider()

    func testContainsKnownWordCaseInsensitively() async {
        let containsLower = await provider.contains("melancholy")
        let containsMixed = await provider.contains("MelanCholy")

        XCTAssertTrue(containsLower)
        XCTAssertTrue(containsMixed)
    }

    func testContainsUnknownWordReturnsFalse() async {
        let result = await provider.contains("zzzznotaword")

        XCTAssertFalse(result)
    }

    func testLookupReturnsFullEntry() async throws {
        let entry = try await provider.lookup("corridor")

        let sense = try XCTUnwrap(entry?.senses.first)
        XCTAssertEqual(entry?.headword, "corridor")
        XCTAssertEqual(sense.partOfSpeech, "noun")
        XCTAssertEqual(sense.chineseGloss, "走廊")
    }

    func testLookupUnknownWordReturnsNil() async throws {
        let entry = try await provider.lookup("notarealword")

        XCTAssertNil(entry)
    }

    func testSearchByPrefixReturnsSortedMatches() async {
        let results = await provider.search(prefix: "mel", limit: 10)

        XCTAssertEqual(results.map(\.headword), ["melancholic", "melancholy", "melody"])
    }

    func testSearchRespectsLimit() async {
        let results = await provider.search(prefix: "in", limit: 2)

        XCTAssertEqual(results.count, 2)
    }

    func testSearchWithEmptyPrefixReturnsEmpty() async {
        let results = await provider.search(prefix: "", limit: 10)

        XCTAssertTrue(results.isEmpty)
    }

    func testStubDataHasNoDuplicateHeadwords() {
        let headwords = StubDictionaryData.entries.map { $0.headword.lowercased() }

        XCTAssertEqual(headwords.count, Set(headwords).count)
    }

    func testStubDataMeetsMinimumSizeFromPRD() {
        XCTAssertGreaterThanOrEqual(StubDictionaryData.entries.count, 100)
    }

    func testRepresentativeAmbiguousWordsExposeOrderedMultipleSenses() async throws {
        let expectations: [(word: String, chineseGlosses: [String])] = [
            ("appreciate", ["欣赏；重视", "感激；感谢", "理解；意识到"]),
            ("brilliant", ["聪颖的；才华横溢的", "极好的；卓越的", "明亮的；鲜艳的"]),
            ("curious", ["好奇的；求知欲强的", "奇怪的；不寻常的"]),
            ("delicate", ["易碎的；脆弱的", "精致的；细腻的", "棘手的；需要谨慎处理的"]),
            ("flourish", ["繁荣；茁壮成长", "挥舞；夸张地展示", "装饰性曲线；花饰"]),
            ("melancholy", ["忧郁；深沉的悲伤", "忧郁的；令人伤感的"]),
            ("profound", ["深刻的；影响深远的", "强烈的；深沉的", "渊博的；富有洞察力的"]),
            ("silence", ["寂静；无声", "沉默；不作回应", "使安静；使沉默"])
        ]

        for expectation in expectations {
            let lookupResult = try await provider.lookup(expectation.word)
            let entry = try XCTUnwrap(lookupResult)
            XCTAssertEqual(
                entry.senses.map(\.chineseGloss),
                expectation.chineseGlosses,
                "\(expectation.word) should preserve its common-sense ordering"
            )
        }
    }

    func testEveryStubSenseHasAChineseGloss() {
        let missingChineseGlosses = StubDictionaryData.entries.flatMap { entry in
            entry.senses.compactMap { sense in
                sense.chineseGloss.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? entry.headword
                    : nil
            }
        }

        XCTAssertTrue(missingChineseGlosses.isEmpty, "Missing Chinese glosses: \(missingChineseGlosses)")
    }

    // PR #3 review: `forms` were modeled but never indexed, so a valid inflected form
    // ("relentlessly") returned false/nil and the candidate resolver under-scored it as
    // out-of-dictionary.
    func testFormResolvesToOwningHeadwordEntry() async throws {
        let relentless = DictionaryEntry(
            id: "relentless",
            headword: "relentless",
            senses: [DictionarySense(partOfSpeech: "adjective", englishGloss: "unceasing", chineseGloss: "无情的")],
            forms: ["relentlessly", "relentlessness"]
        )
        let provider = StubDictionaryProvider(entries: [relentless])

        let containsForm = await provider.contains("Relentlessly")
        XCTAssertTrue(containsForm)
        let entry = try await provider.lookup("relentlessness")
        XCTAssertEqual(entry?.headword, "relentless")
    }

    func testFormCollidingWithAnotherHeadwordLosesToTheHeadword() async throws {
        // Contrived: "melody" appears both as its own headword and as a form of "melodic".
        // Headwords must win regardless of entry order for lookups to be deterministic.
        let melodic = DictionaryEntry(
            id: "melodic",
            headword: "melodic",
            senses: [DictionarySense(partOfSpeech: "adjective", englishGloss: "tuneful", chineseGloss: "旋律优美的")],
            forms: ["melody"]
        )
        let melody = DictionaryEntry(
            id: "melody",
            headword: "melody",
            senses: [DictionarySense(partOfSpeech: "noun", englishGloss: "a tune", chineseGloss: "旋律")]
        )
        let provider = StubDictionaryProvider(entries: [melodic, melody])

        let entry = try await provider.lookup("melody")
        XCTAssertEqual(entry?.headword, "melody")
    }

    func testCollidingFormsResolveToEarliestEntry() async throws {
        let first = DictionaryEntry(
            id: "first",
            headword: "first",
            senses: [DictionarySense(partOfSpeech: "adjective", englishGloss: "1st", chineseGloss: "第一")],
            forms: ["sharedform"]
        )
        let second = DictionaryEntry(
            id: "second",
            headword: "second",
            senses: [DictionarySense(partOfSpeech: "adjective", englishGloss: "2nd", chineseGloss: "第二")],
            forms: ["sharedform"]
        )
        let provider = StubDictionaryProvider(entries: [first, second])

        let entry = try await provider.lookup("sharedform")
        XCTAssertEqual(entry?.headword, "first")
    }

    func testSearchDoesNotSurfaceFormsAsSeparateResults() async {
        let relentless = DictionaryEntry(
            id: "relentless",
            headword: "relentless",
            senses: [DictionarySense(partOfSpeech: "adjective", englishGloss: "unceasing", chineseGloss: "无情的")],
            forms: ["relentlessly"]
        )
        let provider = StubDictionaryProvider(entries: [relentless])

        let results = await provider.search(prefix: "relentless", limit: 10)
        XCTAssertEqual(results.count, 1)
    }
}
