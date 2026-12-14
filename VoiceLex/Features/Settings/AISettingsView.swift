import SwiftUI
import VoiceLexCore

@MainActor
struct AISettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: AISettingsViewModel
    @Binding private var selectedLanguage: String
    @AppStorage(AISettingsKeys.automaticRescueEnabled) private var automaticRescueEnabled = false
    @AppStorage(AISettingsKeys.allowTextContextUpload) private var allowTextContextUpload = false
    @AppStorage(AISettingsKeys.dailyRequestLimit) private var dailyRequestLimit =
        AIConfiguration.default.defaultDailyRequestLimit
    @AppStorage(DefinitionDisplaySettingsKeys.hideEnglishGloss)
    private var hideEnglishGloss = false
    @FocusState private var focusedField: Field?

    /// The SwiftUI-managed text fields that share the screen-level keyboard toolbar.
    /// The number pad uses its own explicit UIKit accessory on iOS 26.
    private enum Field: Hashable {
        case customBaseURL
        case customModel
        case apiKey
    }

    init(selectedLanguage: Binding<String>) {
        _selectedLanguage = selectedLanguage
        _viewModel = State(initialValue: AISettingsViewModel())
    }

    init(
        selectedLanguage: Binding<String>,
        viewModel: AISettingsViewModel
    ) {
        _selectedLanguage = selectedLanguage
        _viewModel = State(initialValue: viewModel)
    }

    var settingsLocale: Locale {
        (AppLanguage(rawValue: selectedLanguage) ?? .system).locale
    }

    func localizedString(_ key: String) -> String {
        AppLocalization.string(key, locale: settingsLocale)
    }

    private var dailyRequestLimitBinding: Binding<Int> {
        Binding(
            get: {
                AIConfiguration.default.clampedDailyRequestLimit(dailyRequestLimit)
            },
            set: { newValue in
                dailyRequestLimit = AIConfiguration.default.clampedDailyRequestLimit(newValue)
            }
        )
    }

    var body: some View {
        Form {
            Section {
                Picker(selection: $selectedLanguage) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(verbatim: language.displayName(locale: settingsLocale))
                            .tag(language.rawValue)
                    }
                } label: {
                    Text(verbatim: localizedString("settings.language.picker"))
                }
                .pickerStyle(.menu)
            } header: {
                Text(verbatim: localizedString("settings.language.section"))
            }

            Section {
                Picker(selection: $viewModel.selectedProvider) {
                    ForEach(viewModel.availableProviders, id: \.self) { provider in
                        Text(
                            verbatim: AppLocalization.providerName(
                                provider,
                                locale: settingsLocale
                            )
                        )
                            .tag(provider)
                    }
                } label: {
                    Text(verbatim: localizedString("settings.provider.picker"))
                }
                .pickerStyle(.menu)
            } header: {
                Text(verbatim: localizedString("settings.provider.section"))
            }

            if viewModel.isCustomProvider {
                Section {
                    TextField(
                        localizedString("settings.custom.baseURL"),
                        text: $viewModel.customBaseURL
                    )
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .focused($focusedField, equals: .customBaseURL)
                    TextField(
                        localizedString("settings.custom.model"),
                        text: $viewModel.customModel
                    )
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .customModel)
                } header: {
                    Text(verbatim: localizedString("settings.custom.section"))
                }
            }

            Section {
                SecureField(
                    viewModel.hasStoredKey
                        ? localizedString("settings.apiKey.saved")
                        : localizedString("settings.apiKey.enter"),
                    text: $viewModel.apiKeyDraft
                )
                .textContentType(.password)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focusedField, equals: .apiKey)

                Button {
                    viewModel.saveKey()
                } label: {
                    Label {
                        Text(verbatim: localizedString("settings.apiKey.save"))
                    } icon: {
                        Image(systemName: "key")
                    }
                }
                .disabled(viewModel.apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button {
                    Task { await viewModel.testConnection() }
                } label: {
                    Label {
                        Text(verbatim: localizedString("settings.apiKey.test"))
                    } icon: {
                        Image(systemName: "network")
                    }
                }
                .disabled(viewModel.connectionState == .testing)

                Button(role: .destructive) {
                    viewModel.deleteKey()
                } label: {
                    Label {
                        Text(verbatim: localizedString("settings.apiKey.delete"))
                    } icon: {
                        Image(systemName: "trash")
                    }
                }
                .disabled(!viewModel.hasStoredKey)

                if let message = viewModel.connectionState.message(locale: settingsLocale) {
                    Text(message)
                        .foregroundStyle(viewModel.connectionState == .succeeded ? .green : .secondary)
                }
            } header: {
                Text(verbatim: localizedString("settings.apiKey.section"))
            }

            Section {
                Toggle(isOn: $automaticRescueEnabled) {
                    Text(verbatim: localizedString("settings.aiRescue.automatic"))
                }
                Toggle(isOn: $allowTextContextUpload) {
                    Text(verbatim: localizedString("settings.aiRescue.allowContext"))
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: localizedString("settings.aiRescue.dailyLimitLabel"))
                    HStack(spacing: 12) {
                        Spacer()
                        NumberPadTextField(
                            value: dailyRequestLimitBinding,
                            range: AIConfiguration.default.dailyRequestLimitRange,
                            placeholder: localizedString("settings.aiRescue.dailyLimitLabel"),
                            doneTitle: localizedString("common.done")
                        )
                        .frame(width: 52, height: 36)
                        .accessibilityValue(String(dailyRequestLimitBinding.wrappedValue))

                        Stepper(
                            value: dailyRequestLimitBinding,
                            in: AIConfiguration.default.dailyRequestLimitRange
                        ) {
                            Text(verbatim: localizedString("settings.aiRescue.dailyLimitLabel"))
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                }
            } header: {
                Text(verbatim: localizedString("settings.aiRescue.section"))
            }

            Section {
                Toggle(isOn: $hideEnglishGloss) {
                    Text(verbatim: localizedString("settings.definition.hideEnglish"))
                }
            } header: {
                Text(verbatim: localizedString("settings.definition.section"))
            }

            Section {
                Text(verbatim: localizedString("settings.privacy.description"))
            } header: {
                Text(verbatim: localizedString("settings.privacy.section"))
            }

            Section {
                NavigationLink {
                    DictionaryAttributionView()
                } label: {
                    Label {
                        Text(verbatim: localizedString("settings.dictionary.about"))
                    } icon: {
                        Image(systemName: "books.vertical")
                    }
                }
            } header: {
                Text(verbatim: localizedString("settings.dictionary.section"))
            }
        }
        .navigationTitle(Text(verbatim: localizedString("settings.title")))
        .environment(\.locale, settingsLocale)
        .onAppear {
            dailyRequestLimit = AIConfiguration.default.clampedDailyRequestLimit(
                dailyRequestLimit
            )
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    dismiss()
                } label: {
                    Text(verbatim: localizedString("common.done"))
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    focusedField = nil
                } label: {
                    Text(verbatim: localizedString("common.done"))
                }
            }
        }
    }
}
