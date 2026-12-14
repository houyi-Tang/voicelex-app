import SwiftUI
import VoiceLexCore

struct ResolvedDefinitionView: View {
    static let maximumVisibleSensesWithEnglishGloss = 3
    static let maximumVisibleSensesWithoutEnglishGloss = 5

    @Environment(\.locale) private var locale
    @State private var isExpanded = false

    let entry: DictionaryEntry
    let showsEnglishGloss: Bool

    @ScaledMetric(relativeTo: .largeTitle) private var headwordSize = 36
    @ScaledMetric(relativeTo: .subheadline) private var partOfSpeechSize = 16
    @ScaledMetric(relativeTo: .title2) private var chineseGlossSize = 24
    @ScaledMetric(relativeTo: .title3) private var englishGlossSize = 18

    init(
        entry: DictionaryEntry,
        showsEnglishGloss: Bool = true,
        initiallyExpanded: Bool = false
    ) {
        self.entry = entry
        self.showsEnglishGloss = showsEnglishGloss
        _isExpanded = State(initialValue: initiallyExpanded)
    }

    var maximumVisibleSenses: Int {
        showsEnglishGloss
            ? Self.maximumVisibleSensesWithEnglishGloss
            : Self.maximumVisibleSensesWithoutEnglishGloss
    }

    var visibleSenses: [DictionarySense] {
        senses(expanded: isExpanded)
    }

    var additionalSenseCount: Int {
        max(0, entry.senses.count - maximumVisibleSenses)
    }

    func senses(expanded: Bool) -> [DictionarySense] {
        expanded
            ? entry.senses
            : Array(entry.senses.prefix(maximumVisibleSenses))
    }

    func visibleEnglishGloss(for sense: DictionarySense) -> String? {
        guard showsEnglishGloss, !sense.englishGloss.isEmpty else { return nil }
        return sense.englishGloss
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text(entry.headword)
                    .font(.system(size: min(headwordSize, 44), weight: .semibold))

                ForEach(Array(visibleSenses.enumerated()), id: \.offset) { index, sense in
                    VStack(spacing: 4) {
                        Text(sense.partOfSpeech)
                            .font(.system(size: min(partOfSpeechSize, 18)))
                            .foregroundStyle(.secondary)

                        Text(sense.chineseGloss)
                            .font(.system(size: min(chineseGlossSize, 30), weight: .medium))

                        if let englishGloss = visibleEnglishGloss(for: sense) {
                            Text(englishGloss)
                                .font(.system(size: min(englishGlossSize, 22)))
                                .foregroundStyle(.secondary)
                        }
                    }

                    if index < visibleSenses.count - 1 {
                        Divider()
                            .padding(.horizontal, 48)
                    }
                }

                if additionalSenseCount > 0 {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        Label(
                            isExpanded
                                ? AppLocalization.string(
                                    "definition.fewerSenses",
                                    locale: locale
                                )
                                : AppLocalization.formatted(
                                    "definition.moreSenses",
                                    locale: locale,
                                    arguments: additionalSenseCount
                                ),
                            systemImage: isExpanded ? "chevron.up" : "chevron.down"
                        )
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxHeight: isExpanded ? 420 : nil)
        .multilineTextAlignment(.center)
    }
}
