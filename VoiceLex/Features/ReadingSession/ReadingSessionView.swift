import SwiftUI
import VoiceLexCore

struct ReadingSessionView: View {
    @Environment(\.locale) private var locale
    @AppStorage(DefinitionDisplaySettingsKeys.hideEnglishGloss)
    private var hideEnglishGloss = false
    private let pageContext: PageContext?
    @State private var viewModel: ReadingSessionViewModel

    init(
        pageContext: PageContext? = nil,
        viewModel: ReadingSessionViewModel? = nil
    ) {
        self.pageContext = pageContext
        _viewModel = State(initialValue: viewModel ?? ReadingSessionViewModel())
    }

    private var isRunning: Bool {
        switch viewModel.state {
        case .idle: return false
        default: return true
        }
    }

    private var isPreparingSpeechRecognition: Bool {
        viewModel.state == .preparingSpeechRecognition
    }

    var body: some View {
        VStack(spacing: 24) {
            Text(viewModel.state.statusText(locale: locale))
                .font(.title2)
                .foregroundStyle(.secondary)

            resultView
                .frame(maxWidth: .infinity, minHeight: 160)

            Button {
                Task {
                    if isRunning {
                        await viewModel.stopSession()
                    } else {
                        await viewModel.startSession()
                    }
                }
            } label: {
                Text(sessionButtonTitle)
            }
            .font(.title3.bold())
            .buttonStyle(.borderedProminent)

            List(Array(viewModel.finalTranscripts.enumerated().reversed()), id: \.offset) { _, transcript in
                Text(transcript)
            }
            .listStyle(.plain)
        }
        .padding()
        .onChange(of: pageContext?.id, initial: true) {
            viewModel.updatePageContext(pageContext)
        }
    }

    @ViewBuilder
    private var resultView: some View {
        switch viewModel.state {
        case .resolved(let entry):
            ResolvedDefinitionView(
                entry: entry,
                showsEnglishGloss: !hideEnglishGloss
            )
        case .ambiguous(let candidates):
            ambiguousView(candidates)
        default:
            transcriptView
        }
    }

    private var transcriptView: some View {
        VStack(spacing: 8) {
            if isPreparingSpeechRecognition {
                ProgressView()
                    .controlSize(.large)
            } else {
                Text(viewModel.partialTranscript.isEmpty ? "—" : viewModel.partialTranscript)
                    .font(.system(size: 36, weight: .semibold))
                    .multilineTextAlignment(.center)
            }

            if let latency = viewModel.lastUtteranceLatencyMilliseconds {
                Text(
                    AppLocalization.formatted(
                        "reading.latency",
                        locale: locale,
                        arguments: Int(latency)
                    )
                )
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func ambiguousView(_ candidates: [WordCandidate]) -> some View {
        VStack(spacing: 8) {
            ForEach(candidates) { candidate in
                Button(candidate.word) {
                    Task { await viewModel.selectCandidate(candidate) }
                }
                .buttonStyle(.bordered)
            }

            if viewModel.canAskAI {
                Button {
                    Task { await viewModel.askAI() }
                } label: {
                    if viewModel.isAIRequestInFlight {
                        ProgressView()
                    } else {
                        Label("reading.askAI", systemImage: "sparkles")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isAIRequestInFlight)
            }

            if let error = viewModel.aiStatusError {
                Text(error.message(locale: locale))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var sessionButtonTitle: String {
        if isPreparingSpeechRecognition {
            return AppLocalization.string("common.cancel", locale: locale)
        }
        return isRunning
            ? AppLocalization.string("reading.pause", locale: locale)
            : AppLocalization.string("reading.start", locale: locale)
    }
}

#Preview {
    ReadingSessionView()
}
