//
//  VoiceLexApp.swift
//  VoiceLex
//
//  Created by Houyi Tang on 7/15/26.
//

import os
import SwiftUI
import VoiceLexCore

@main
struct VoiceLexApp: App {
    @State private var pageContext: PageContext?
    @State private var isPresentingCamera = false
    @State private var isPresentingSettings = false
    @State private var readingSessionViewModel = ReadingSessionViewModel()
    @AppStorage(AppLanguage.storageKey) private var selectedLanguage = AppLanguage.system.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: selectedLanguage) ?? .system
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                ReadingSessionView(
                    pageContext: pageContext,
                    viewModel: readingSessionViewModel
                )
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                Task {
                                    if await readingSessionViewModel.prepareForCameraPresentation() {
                                        isPresentingCamera = true
                                    }
                                }
                            } label: {
                                Image(systemName: pageContext == nil ? "camera" : "doc.text.viewfinder")
                            }
                            .accessibilityLabel(
                                pageContext == nil
                                    ? AppLocalization.string(
                                        "accessibility.photographPage",
                                        locale: appLanguage.locale
                                    )
                                    : AppLocalization.string(
                                        "accessibility.replacePageContext",
                                        locale: appLanguage.locale
                                    )
                            )
                            .disabled(!readingSessionViewModel.canPresentCamera)
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                isPresentingSettings = true
                            } label: {
                                Image(systemName: "gearshape")
                            }
                            .accessibilityLabel(
                                AppLocalization.string(
                                    "accessibility.settings",
                                    locale: appLanguage.locale
                                )
                            )
                        }
                    }
            }
            .environment(\.locale, appLanguage.locale)
            .task(priority: .utility) {
                do {
                    AppLogger.speech.info("Starting proactive speech asset preparation")
                    try await SpeechAssetInventoryManager.shared.prepare(
                        locale: Locale(identifier: "en-US")
                    )
                    AppLogger.speech.info("Proactive speech asset preparation completed")
                } catch {
                    AppLogger.speech.error(
                        "Proactive speech asset preparation failed; Start will retry: \(String(describing: error), privacy: .public)"
                    )
                }
            }
            .sheet(
                isPresented: $isPresentingCamera,
                onDismiss: {
                    Task {
                        await readingSessionViewModel.resumeAfterCameraPresentation()
                    }
                }
            ) {
                NavigationStack {
                    CameraContextView { context in
                        pageContext = context
                    }
                }
            }
            .sheet(isPresented: $isPresentingSettings) {
                NavigationStack {
                    AISettingsView(selectedLanguage: $selectedLanguage)
                }
                .environment(\.locale, appLanguage.locale)
            }
        }
    }
}
