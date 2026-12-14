import UIKit

final class DocumentCameraCoordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
    private let onCapture: (UIImage) -> Void
    private let onCancel: () -> Void
    private let onError: (AppError) -> Void

    init(
        onCapture: @escaping (UIImage) -> Void,
        onCancel: @escaping () -> Void,
        onError: @escaping (AppError) -> Void
    ) {
        self.onCapture = onCapture
        self.onCancel = onCancel
        self.onError = onError
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        onCancel()
    }

    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        guard let image = info[.originalImage] as? UIImage else {
            onError(.invalidCameraImage)
            return
        }
        onCapture(image)
    }
}
