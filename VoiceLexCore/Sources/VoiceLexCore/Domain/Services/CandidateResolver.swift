public actor CandidateResolver {
    private static let latinSearchPrefixes = Array("abcdefghijklmnopqrstuvwxyz").map(String.init)

    private let dictionary: any DictionaryProviding
    private let decisionConfiguration: CandidateDecisionConfiguration
    private let normalizer: TranscriptNormalizer

    public init(
        dictionary: any DictionaryProviding,
        decisionConfiguration: CandidateDecisionConfiguration = .default,
        normalizer: TranscriptNormalizer = TranscriptNormalizer()
    ) {
        self.dictionary = dictionary
        self.decisionConfiguration = decisionConfiguration
        self.normalizer = normalizer
    }

    public func resolve(_ input: CandidateResolutionInput) async throws -> ResolutionDecision {
        let candidates = try await rankedCandidates(for: input)
        guard let topCandidate = candidates.first else {
            return .retry
        }

        let secondScore = candidates.dropFirst().first?.finalScore ?? 0
        let margin = topCandidate.finalScore - secondScore
        if topCandidate.finalScore >= decisionConfiguration.autoAcceptThreshold,
           margin >= decisionConfiguration.minimumMargin {
            return .autoAccept(topCandidate)
        }

        if topCandidate.finalScore >= decisionConfiguration.pageContextAcceptThreshold,
           topCandidate.componentScores.pageContextScore >= 1 {
            return .autoAccept(topCandidate)
        }

        let visibleCandidates = Array(candidates.prefix(input.maxCandidates))
        if topCandidate.finalScore < decisionConfiguration.aiEscalationThreshold {
            return visibleCandidates.isEmpty ? .retry : .needsAI(visibleCandidates)
        }

        return .showCandidates(visibleCandidates)
    }

    public func rankedCandidates(for input: CandidateResolutionInput) async throws -> [WordCandidate] {
        var candidatesByWord: [String: WordCandidate] = [:]

        try await addIntentCandidates(input: input, into: &candidatesByWord)
        try await addAlternateCandidates(input: input, into: &candidatesByWord)
        try await addPageContextCandidates(input: input, into: &candidatesByWord)
        try await addEditDistanceCandidates(input: input, into: &candidatesByWord)
        try await addRecentHistoryCandidates(input: input, into: &candidatesByWord)

        return candidatesByWord.values.sorted {
            if $0.finalScore == $1.finalScore {
                return $0.word < $1.word
            }
            return $0.finalScore > $1.finalScore
        }
    }

    private func addIntentCandidates(
        input: CandidateResolutionInput,
        into candidatesByWord: inout [String: WordCandidate]
    ) async throws {
        switch input.intent {
        case .spokenWord(let word):
            try await addCandidate(
                word: word,
                source: .exactTranscript,
                input: input,
                candidatesByWord: &candidatesByWord
            )
        case .spelledLetters(let letters):
            try await addCandidate(
                word: String(letters),
                source: .spellingParser,
                input: input,
                candidatesByWord: &candidatesByWord
            )
        case .unknown:
            let normalized = normalizedWord(input.transcript)
            if !normalized.isEmpty {
                try await addCandidate(
                    word: normalized,
                    source: .exactTranscript,
                    input: input,
                    candidatesByWord: &candidatesByWord
                )
            }
        }
    }

    private func addAlternateCandidates(
        input: CandidateResolutionInput,
        into candidatesByWord: inout [String: WordCandidate]
    ) async throws {
        for alternate in input.alternateTranscripts {
            try await addCandidate(
                word: alternate,
                source: .alternateTranscript,
                input: input,
                candidatesByWord: &candidatesByWord
            )
        }
    }

    private func addPageContextCandidates(
        input: CandidateResolutionInput,
        into candidatesByWord: inout [String: WordCandidate]
    ) async throws {
        for pageWord in input.pageWords {
            try await addCandidate(
                word: pageWord,
                source: .pageContext,
                input: input,
                candidatesByWord: &candidatesByWord
            )
        }
    }

    private func addEditDistanceCandidates(
        input: CandidateResolutionInput,
        into candidatesByWord: inout [String: WordCandidate]
    ) async throws {
        let query = queryWord(from: input)
        guard !query.isEmpty else { return }

        let entries = await fuzzySearchEntries(for: query)
        for entry in entries {
            guard EditDistance.distance(query, entry.headword.lowercased()) <= 2 else { continue }
            try await addCandidate(
                word: entry.headword,
                source: .editDistance,
                input: input,
                candidatesByWord: &candidatesByWord
            )
        }
    }

    private func fuzzySearchEntries(for query: String) async -> [DictionaryEntry] {
        let matchingPrefix = String(query.prefix(1))
        let directPrefixes = directSearchPrefixes(for: query)
        let directMatches = await editDistanceMatches(
            query: query,
            prefixes: directPrefixes,
            limit: 100
        )
        if !directMatches.isEmpty {
            return directMatches
        }

        let firstLetterPrefixes = firstLetterSearchPrefixes(for: query)
        let firstLetterMatches = await editDistanceMatches(
            query: query,
            prefixes: firstLetterPrefixes,
            limit: 50
        )
        if !firstLetterMatches.isEmpty {
            return firstLetterMatches
        }

        // Keep a bounded alphabet fallback for very short queries and errors near the start.
        var alphabetEntries: [DictionaryEntry] = []
        for prefix in Self.latinSearchPrefixes where prefix != matchingPrefix {
            alphabetEntries.append(contentsOf: await dictionary.search(prefix: prefix, limit: 50))
        }
        alphabetEntries.append(contentsOf: await dictionary.search(prefix: matchingPrefix, limit: 50))

        return entriesWithinEditDistance(alphabetEntries, of: query)
    }

    private func directSearchPrefixes(for query: String) -> [String] {
        guard !query.isEmpty else { return [] }
        let longestCount = max(1, query.count - 2)
        let shortestCount = min(2, longestCount)

        var prefixes: [String] = []
        for count in stride(from: longestCount, through: shortestCount, by: -1) {
            prefixes.append(String(query.prefix(count)))
        }
        if shortestCount > 1 {
            prefixes.append(String(query.prefix(1)))
        }
        return unique(prefixes)
    }

    private func firstLetterSearchPrefixes(for query: String) -> [String] {
        guard !query.isEmpty else { return [] }
        let queryWithoutFirst = String(query.dropFirst())
        var prefixes = [String(queryWithoutFirst.prefix(4))]

        let retainedSuffix = String(queryWithoutFirst.prefix(3))
        let insertedSuffix = String(query.prefix(3))
        for letter in Self.latinSearchPrefixes {
            prefixes.append(letter + retainedSuffix)
            prefixes.append(letter + insertedSuffix)
        }
        return unique(prefixes.filter { !$0.isEmpty })
    }

    private func editDistanceMatches(
        query: String,
        prefixes: [String],
        limit: Int
    ) async -> [DictionaryEntry] {
        var entries: [DictionaryEntry] = []
        for prefix in prefixes {
            entries.append(contentsOf: await dictionary.search(prefix: prefix, limit: limit))
        }
        return entriesWithinEditDistance(entries, of: query)
    }

    private func entriesWithinEditDistance(
        _ entries: [DictionaryEntry],
        of query: String
    ) -> [DictionaryEntry] {
        var entriesByID: [String: DictionaryEntry] = [:]
        for entry in entries
        where EditDistance.distance(query, entry.headword.lowercased()) <= 2 {
            entriesByID[entry.id] = entry
        }
        return Array(entriesByID.values)
    }

    private func unique(_ values: [String]) -> [String] {
        var seen: Set<String> = []
        return values.filter { seen.insert($0).inserted }
    }

    private func addRecentHistoryCandidates(
        input: CandidateResolutionInput,
        into candidatesByWord: inout [String: WordCandidate]
    ) async throws {
        for recentWord in input.recentWords {
            try await addCandidate(
                word: recentWord,
                source: .recentHistory,
                input: input,
                candidatesByWord: &candidatesByWord
            )
        }
    }

    private func addCandidate(
        word: String,
        source: CandidateSource,
        input: CandidateResolutionInput,
        candidatesByWord: inout [String: WordCandidate]
    ) async throws {
        let normalized = normalizedWord(word)
        guard !normalized.isEmpty else { return }

        let breakdown = try await score(
            word: normalized,
            originalWord: word,
            source: source,
            input: input
        )
        let candidate = WordCandidate(
            word: word,
            normalizedWord: normalized,
            source: source,
            componentScores: breakdown,
            finalScore: finalScore(breakdown: breakdown, input: input)
        )

        if let existing = candidatesByWord[normalized] {
            if candidate.finalScore > existing.finalScore {
                candidatesByWord[normalized] = candidate
            }
        } else {
            candidatesByWord[normalized] = candidate
        }
    }

    private func finalScore(breakdown: CandidateScoreBreakdown, input: CandidateResolutionInput) -> Double {
        let weights = weights(for: input)

        return (
            weights.speechConfidence * breakdown.speechConfidence
            + weights.dictionaryValidity * breakdown.dictionaryValidity
            + weights.phoneticSimilarity * breakdown.phoneticSimilarity
            + weights.spellingSimilarity * breakdown.spellingSimilarity
            + weights.pageContextScore * breakdown.pageContextScore
            + weights.commonWordFrequency * breakdown.commonWordFrequency
            + weights.userHistoryScore * breakdown.userHistoryScore
        ).clampedScore
    }

    private func score(
        word: String,
        originalWord: String,
        source: CandidateSource,
        input: CandidateResolutionInput
    ) async throws -> CandidateScoreBreakdown {
        let dictionaryEntry = try await dictionary.lookup(word)
        let query = queryWord(from: input)
        let spellingSimilarity = spellingSimilarity(word: word, source: source, query: query, input: input)

        return CandidateScoreBreakdown(
            speechConfidence: speechConfidence(for: source, input: input),
            dictionaryValidity: dictionaryEntry == nil ? properNounFallbackScore(
                for: originalWord,
                source: source,
                input: input
            ) : 1,
            phoneticSimilarity: phoneticProxySimilarity(word: word, query: query),
            spellingSimilarity: spellingSimilarity,
            pageContextScore: pageContextScore(word: word, input: input),
            commonWordFrequency: frequencyScore(for: dictionaryEntry),
            userHistoryScore: recentHistoryScore(word: word, input: input)
        )
    }

    private func speechConfidence(for source: CandidateSource, input: CandidateResolutionInput) -> Double {
        switch source {
        case .exactTranscript:
            return input.speechConfidence
        case .alternateTranscript:
            return input.speechConfidence * 0.85
        case .spellingParser:
            return 0.95
        case .pageContext:
            return input.speechConfidence * 0.60
        case .editDistance:
            return input.speechConfidence * 0.55
        case .recentHistory:
            return input.speechConfidence * 0.50
        case .phoneticMatch, .ai:
            return input.speechConfidence
        }
    }

    private func spellingSimilarity(
        word: String,
        source: CandidateSource,
        query: String,
        input: CandidateResolutionInput
    ) -> Double {
        if source == .spellingParser {
            return 1
        }

        guard !query.isEmpty else { return 0 }
        let similarity = EditDistance.similarity(word, query)
        return input.mode == .spell ? max(similarity, 0.75) : similarity
    }

    private func pageContextScore(word: String, input: CandidateResolutionInput) -> Double {
        let pageWords = input.pageWords.map(normalizedWord)
        if pageWords.contains(word) {
            return 1
        }

        guard pageWords.contains(where: { EditDistance.distance(word, $0) <= 1 }) else {
            return 0
        }
        return 0.70
    }

    private func recentHistoryScore(word: String, input: CandidateResolutionInput) -> Double {
        input.recentWords.map(normalizedWord).contains(word) ? 1 : 0
    }

    private func phoneticProxySimilarity(word: String, query: String) -> Double {
        guard !query.isEmpty else { return 0 }
        return EditDistance.similarity(word, query)
    }

    private func frequencyScore(for entry: DictionaryEntry?) -> Double {
        guard let rank = entry?.frequencyRank else {
            return entry == nil ? 0 : 0.75
        }

        return (1 - (Double(rank - 1) / 10_000)).clampedScore
    }

    private func properNounFallbackScore(
        for word: String,
        source: CandidateSource,
        input: CandidateResolutionInput
    ) -> Double {
        guard word.first?.isUppercase == true else { return 0 }
        guard source == .spellingParser || pageContextScore(word: normalizedWord(word), input: input) >= 1 else {
            return 0
        }
        return 0.50
    }

    private func weights(for input: CandidateResolutionInput) -> CandidateScoringWeights {
        switch input.mode {
        case .spell:
            return .spellingMode
        case .auto, .word:
            if case .spelledLetters = input.intent {
                return .spellingMode
            }
            return .default
        }
    }

    private func queryWord(from input: CandidateResolutionInput) -> String {
        switch input.intent {
        case .spokenWord(let word):
            return normalizedWord(word)
        case .spelledLetters(let letters):
            return normalizedWord(String(letters))
        case .unknown:
            return normalizedWord(input.transcript)
        }
    }

    private func normalizedWord(_ word: String) -> String {
        normalizer.normalize(word).replacingOccurrences(of: " ", with: "")
    }
}
