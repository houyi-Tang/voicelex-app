public struct DictionaryEntry: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let headword: String
    public let pronunciations: [Pronunciation]
    public let senses: [DictionarySense]
    public let forms: [String]
    public let frequencyRank: Int?

    public init(
        id: String,
        headword: String,
        pronunciations: [Pronunciation] = [],
        senses: [DictionarySense],
        forms: [String] = [],
        frequencyRank: Int? = nil
    ) {
        self.id = id
        self.headword = headword
        self.pronunciations = pronunciations
        self.senses = senses
        self.forms = forms
        self.frequencyRank = frequencyRank
    }
}

public struct Pronunciation: Codable, Equatable, Sendable {
    public let ipa: String

    public init(ipa: String) {
        self.ipa = ipa
    }
}

public struct DictionarySense: Codable, Equatable, Sendable {
    public let partOfSpeech: String
    public let englishGloss: String
    public let chineseGloss: String

    public init(partOfSpeech: String, englishGloss: String, chineseGloss: String) {
        self.partOfSpeech = partOfSpeech
        self.englishGloss = englishGloss
        self.chineseGloss = chineseGloss
    }
}
