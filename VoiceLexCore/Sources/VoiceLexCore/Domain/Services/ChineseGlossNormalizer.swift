import Foundation

/// Normalizes dictionary Chinese glosses to Simplified Chinese for display.
///
/// The bundled FreeDict/Wiktionary data mixes scripts: about a fifth of its senses use
/// Traditional characters, and many list both forms side by side (`算盘；算盤`). This converts
/// with ICU's system `Hant-Hans` transform (no bundled tables or third-party data) and then
/// drops the duplicates that conversion creates within a `；`-separated gloss list.
///
/// ICU converts character by character, so a few one-to-many characters can pick the common
/// mapping in a rare phrase (for example `乾` in a proper name). That trade-off is accepted:
/// the source data is the same either way, only its displayed script changes.
public enum ChineseGlossNormalizer {
    private static let separator: Character = "；"

    public static func simplified(_ gloss: String) -> String {
        let converted = gloss.applyingTransform(StringTransform("Hant-Hans"), reverse: false) ?? gloss
        guard converted.contains(separator) else { return converted }

        var seen: Set<String> = []
        var items: [String] = []
        for item in converted.split(separator: separator, omittingEmptySubsequences: false) {
            let trimmed = item.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            if seen.insert(trimmed).inserted {
                items.append(trimmed)
            }
        }
        return items.joined(separator: String(separator))
    }
}
