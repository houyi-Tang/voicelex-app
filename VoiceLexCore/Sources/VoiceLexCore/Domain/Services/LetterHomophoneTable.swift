public struct LetterHomophoneTable: Sendable {
    private let lettersByToken: [String: Character]

    public init() {
        self.lettersByToken = [
            "a": "a", "ay": "a", "aye": "a",
            "b": "b", "bee": "b", "be": "b",
            "c": "c", "see": "c", "sea": "c",
            "d": "d", "dee": "d",
            "e": "e", "ee": "e",
            "f": "f", "ef": "f", "eff": "f",
            "g": "g", "gee": "g",
            "h": "h", "aitch": "h", "haitch": "h",
            "i": "i", "eye": "i",
            "j": "j", "jay": "j",
            "k": "k", "kay": "k",
            "l": "l", "el": "l", "ell": "l",
            "m": "m", "em": "m",
            "n": "n", "en": "n",
            "o": "o", "oh": "o",
            "p": "p", "pea": "p", "pee": "p",
            "q": "q", "cue": "q", "queue": "q",
            "r": "r", "are": "r", "ar": "r",
            "s": "s", "ess": "s",
            "t": "t", "tea": "t", "tee": "t",
            "u": "u", "you": "u",
            "v": "v", "vee": "v",
            "w": "w", "doubleyou": "w", "doubleu": "w",
            "x": "x", "ex": "x",
            "y": "y", "why": "y",
            "z": "z", "zee": "z", "zed": "z"
        ]
    }

    public func letter(for token: String) -> Character? {
        lettersByToken[token]
    }
}
