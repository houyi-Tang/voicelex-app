import SwiftUI
import VoiceLexCore

struct PageContextPreview: View {
    let context: PageContext

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 24) {
                    metric(value: context.lines.count, label: "camera.metric.lines")
                    metric(value: context.uniqueWords.count, label: "camera.metric.words")
                    metric(value: context.sentences.count, label: "camera.metric.sentences")
                }

                Divider()

                Text(context.normalizedText)
                    .font(.body)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
        }
    }

    private func metric(value: Int, label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value, format: .number)
                .font(.title2.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
