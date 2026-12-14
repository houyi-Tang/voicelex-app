import XCTest
@testable import VoiceLexCore

final class CandidateResolverTests: XCTestCase {
    private let resolver = CandidateResolver(dictionary: StubDictionaryProvider())

    func testExactDictionaryTranscriptAutoAcceptsWhenMarginIsHigh() async throws {
        let input = CandidateResolutionInput(
            transcript: "melancholy",
            speechConfidence: 1,
            intent: .spokenWord("melancholy"),
            mode: .word
        )

        let decision = try await resolver.resolve(input)

        guard case .autoAccept(let candidate) = decision else {
            return XCTFail("Expected auto accept, got \(decision)")
        }
        XCTAssertEqual(candidate.normalizedWord, "melancholy")
        XCTAssertEqual(candidate.source, .exactTranscript)
    }

    func testSpelledLettersUseSpellingWeightedScoring() async throws {
        let input = CandidateResolutionInput(
            transcript: "spell em ee el ay en see aitch oh el why",
            intent: .spelledLetters(Array("melancholy")),
            mode: .spell
        )

        let candidates = try await resolver.rankedCandidates(for: input)

        XCTAssertEqual(candidates.first?.normalizedWord, "melancholy")
        XCTAssertEqual(candidates.first?.source, .spellingParser)
        XCTAssertEqual(candidates.first?.componentScores.spellingSimilarity, 1)
    }

    func testEditDistanceFindsNearbyDictionaryCandidate() async throws {
        let input = CandidateResolutionInput(
            transcript: "melancholyy",
            speechConfidence: 0.45,
            intent: .spokenWord("melancholyy"),
            mode: .word
        )

        let candidates = try await resolver.rankedCandidates(for: input)

        XCTAssertTrue(candidates.contains { $0.normalizedWord == "melancholy" && $0.source == .editDistance })
    }

    func testEditDistanceFindsCandidateWhenFirstLetterIsWrong() async throws {
        let input = CandidateResolutionInput(
            transcript: "zelancholy",
            speechConfidence: 0.45,
            intent: .spokenWord("zelancholy"),
            mode: .word
        )

        let candidates = try await resolver.rankedCandidates(for: input)

        XCTAssertTrue(candidates.contains { $0.normalizedWord == "melancholy" && $0.source == .editDistance })
    }

    func testEditDistanceUsesSpecificPrefixInLargeDictionaryBucket() async throws {
        let fillerEntries = (0..<75).map { index in
            DictionaryEntry(
                id: "ca-\(index)",
                headword: "ca\(String(format: "%03d", index))",
                senses: [
                    DictionarySense(
                        partOfSpeech: "noun",
                        englishGloss: "filler",
                        chineseGloss: "占位"
                    )
                ]
            )
        }
        let corridor = DictionaryEntry(
            id: "corridor",
            headword: "corridor",
            senses: [
                DictionarySense(
                    partOfSpeech: "noun",
                    englishGloss: "a passage",
                    chineseGloss: "走廊"
                )
            ]
        )
        let crowdedResolver = CandidateResolver(
            dictionary: StubDictionaryProvider(entries: fillerEntries + [corridor])
        )
        let input = CandidateResolutionInput(
            transcript: "corridore",
            speechConfidence: 0.45,
            intent: .spokenWord("corridore"),
            mode: .word
        )

        let candidates = try await crowdedResolver.rankedCandidates(for: input)

        XCTAssertTrue(
            candidates.contains {
                $0.normalizedWord == "corridor" && $0.source == .editDistance
            }
        )
    }

    func testPageContextExactMatchCanAutoAcceptAtLowerThreshold() async throws {
        let input = CandidateResolutionInput(
            transcript: "corridore",
            speechConfidence: 0.40,
            intent: .spokenWord("corridore"),
            mode: .auto,
            pageWords: ["corridor"]
        )

        let decision = try await resolver.resolve(input)

        guard case .autoAccept(let candidate) = decision else {
            return XCTFail("Expected page context auto accept, got \(decision)")
        }
        XCTAssertEqual(candidate.normalizedWord, "corridor")
        XCTAssertEqual(candidate.componentScores.pageContextScore, 1)
    }

    func testAmbiguousMiddleScoreShowsCandidates() async throws {
        let input = CandidateResolutionInput(
            transcript: "mel",
            alternateTranscripts: ["melody"],
            speechConfidence: 0.75,
            intent: .spokenWord("mel"),
            mode: .auto
        )

        let decision = try await resolver.resolve(input)

        guard case .showCandidates(let candidates) = decision else {
            return XCTFail("Expected candidates, got \(decision)")
        }
        XCTAssertFalse(candidates.isEmpty)
        XCTAssertLessThanOrEqual(candidates.count, 3)
    }

    func testLowConfidenceUnknownNeedsAIWhenCandidatesExist() async throws {
        let input = CandidateResolutionInput(
            transcript: "zzmelancholy",
            alternateTranscripts: ["melancholy"],
            speechConfidence: 0.10,
            intent: .unknown("zzmelancholy"),
            mode: .auto
        )

        let decision = try await resolver.resolve(input)

        guard case .needsAI(let candidates) = decision else {
            return XCTFail("Expected AI escalation, got \(decision)")
        }
        XCTAssertFalse(candidates.isEmpty)
    }

    func testRecentHistoryAddsLightBoostWithoutDominating() async throws {
        let input = CandidateResolutionInput(
            transcript: "melancholy",
            speechConfidence: 1,
            intent: .spokenWord("melancholy"),
            mode: .word,
            recentWords: ["melody"]
        )

        let candidates = try await resolver.rankedCandidates(for: input)
        let recent = try XCTUnwrap(candidates.first { $0.normalizedWord == "melody" })

        XCTAssertEqual(recent.componentScores.userHistoryScore, 1)
        XCTAssertNotEqual(candidates.first?.normalizedWord, "melody")
    }

    func testCapitalizedUnknownWordDoesNotAssumeProperNoun() async throws {
        let input = CandidateResolutionInput(
            transcript: "Aurelia",
            speechConfidence: 0.80,
            intent: .spokenWord("Aurelia"),
            mode: .word
        )

        let candidate = try await resolver.rankedCandidates(for: input).first

        XCTAssertEqual(candidate?.normalizedWord, "aurelia")
        XCTAssertEqual(candidate?.componentScores.dictionaryValidity, 0)
    }

    func testSpelledCapitalizedUnknownWordKeepsProperNounFallback() async throws {
        let input = CandidateResolutionInput(
            transcript: "spell Aurelia",
            intent: .spelledLetters(Array("Aurelia")),
            mode: .spell
        )

        let candidate = try await resolver.rankedCandidates(for: input).first

        XCTAssertEqual(candidate?.normalizedWord, "aurelia")
        XCTAssertEqual(candidate?.componentScores.dictionaryValidity, 0.5)
    }
}
