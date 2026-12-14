import SwiftUI
import UIKit

struct DocumentCameraView: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void
    let onCancel: () -> Void
    let onError: (AppError) -> Void

    func makeCoordinator() -> DocumentCameraCoordinator {
        DocumentCameraCoordinator(
            onCapture: onCapture,
            onCancel: onCancel,
            onError: onError
        )
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
}
