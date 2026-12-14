import SwiftUI
import UIKit
import VoiceLexCore

struct CameraContextView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var viewModel: CameraContextViewModel
    @State private var isPresentingCamera = false

    private let onComplete: (PageContext) -> Void

    init(
        recognizer: any TextRecognizing = VisionOCRService(),
        onComplete: @escaping (PageContext) -> Void
    ) {
        _viewModel = State(initialValue: CameraContextViewModel(recognizer: recognizer))
        self.onComplete = onComplete
    }

    var body: some View {
        VStack(spacing: 16) {
            if viewModel.isProcessing {
                Spacer()
                ProgressView("camera.readingPage")
                Spacer()
            } else if let context = viewModel.pageContext {
                PageContextPreview(context: context)
            } else {
                Spacer()
                ContentUnavailableView(
                    "camera.noPage",
                    systemImage: "doc.text.viewfinder"
                )
                Spacer()
            }

            Button {
                presentCamera()
            } label: {
                Label(
                    viewModel.pageContext == nil
                        ? AppLocalization.string("camera.photographPage", locale: locale)
                        : AppLocalization.string("camera.retakePage", locale: locale),
                    systemImage: "camera"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isProcessing)
            .padding(.horizontal)
        }
        .navigationTitle("camera.title")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("common.cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("camera.usePage") {
                    guard let context = viewModel.pageContext else { return }
                    onComplete(context)
                    dismiss()
                }
                .disabled(viewModel.pageContext == nil)
            }
        }
        .fullScreenCover(isPresented: $isPresentingCamera) {
            DocumentCameraView(
                onCapture: { image in
                    isPresentingCamera = false
                    Task { await viewModel.process(image) }
                },
                onCancel: {
                    isPresentingCamera = false
                },
                onError: { error in
                    isPresentingCamera = false
                    viewModel.error = error
                }
            )
            .ignoresSafeArea()
        }
        .alert(
            "camera.scanFailed",
            isPresented: Binding(
                get: { viewModel.error != nil },
                set: { if !$0 { viewModel.error = nil } }
            ),
            presenting: viewModel.error
        ) { _ in
            Button("common.ok", role: .cancel) {}
        } message: { error in
            Text(error.localizedDescription(locale: locale))
        }
    }

    private func presentCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            viewModel.reportCameraUnavailable()
            return
        }
        isPresentingCamera = true
    }
}
