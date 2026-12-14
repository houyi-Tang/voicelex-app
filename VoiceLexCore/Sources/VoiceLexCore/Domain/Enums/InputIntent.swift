public enum InputIntent: Equatable, Codable, Sendable {
    case spokenWord(String)
    case spelledLetters([Character])
    case unknown(String)
}

private enum InputIntentCodingKeys: String, CodingKey {
    case type
    case value
}

public extension InputIntent {
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: InputIntentCodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "spokenWord":
            self = .spokenWord(try container.decode(String.self, forKey: .value))
        case "spelledLetters":
            let value = try container.decode(String.self, forKey: .value)
            self = .spelledLetters(Array(value))
        case "unknown":
            self = .unknown(try container.decode(String.self, forKey: .value))
        default:
            self = .unknown(try container.decodeIfPresent(String.self, forKey: .value) ?? "")
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: InputIntentCodingKeys.self)

        switch self {
        case .spokenWord(let word):
            try container.encode("spokenWord", forKey: .type)
            try container.encode(word, forKey: .value)
        case .spelledLetters(let letters):
            try container.encode("spelledLetters", forKey: .type)
            try container.encode(String(letters), forKey: .value)
        case .unknown(let transcript):
            try container.encode("unknown", forKey: .type)
            try container.encode(transcript, forKey: .value)
        }
    }
}
