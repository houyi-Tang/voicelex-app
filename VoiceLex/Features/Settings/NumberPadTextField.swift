import SwiftUI
import UIKit

/// A numeric field with an explicit UIKit input accessory. SwiftUI's `.keyboard` toolbar
/// is not reliably attached to the redesigned number pad on iOS 26 physical devices.
struct NumberPadTextField: UIViewRepresentable {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let placeholder: String
    let doneTitle: String

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UITextField {
        let textField = UITextField()
        context.coordinator.textField = textField
        textField.delegate = context.coordinator
        textField.keyboardType = .numberPad
        textField.borderStyle = .roundedRect
        textField.textAlignment = .right
        Self.configureCompactSizing(textField)
        textField.font = .monospacedDigitSystemFont(
            ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize,
            weight: .regular
        )
        textField.adjustsFontForContentSizeCategory = true
        textField.inputAccessoryView = Self.makeInputAccessoryToolbar(
            doneTitle: doneTitle,
            target: context.coordinator,
            action: #selector(Coordinator.doneTapped)
        )
        textField.addTarget(
            context.coordinator,
            action: #selector(Coordinator.textDidChange(_:)),
            for: .editingChanged
        )
        update(textField)
        return textField
    }

    func updateUIView(_ textField: UITextField, context: Context) {
        context.coordinator.parent = self
        // The row already has a visible label. Reusing that long localized string as a
        // placeholder makes UITextField's intrinsic width escape a compact SwiftUI frame.
        textField.placeholder = nil
        textField.accessibilityLabel = placeholder
        textField.accessibilityValue = String(value)
        context.coordinator.doneButton?.title = doneTitle
        update(textField)
    }

    func sizeThatFits(
        _ proposal: ProposedViewSize,
        uiView: UITextField,
        context: Context
    ) -> CGSize? {
        guard let width = proposal.width else { return nil }
        return CGSize(
            width: width,
            height: proposal.height ?? uiView.intrinsicContentSize.height
        )
    }

    static func configureCompactSizing(_ textField: UITextField) {
        textField.clipsToBounds = true
        textField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        textField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }

    static func makeInputAccessoryToolbar(
        doneTitle: String,
        target: Any?,
        action: Selector?
    ) -> UIToolbar {
        let toolbar = UIToolbar()
        toolbar.autoresizingMask = [.flexibleWidth]
        toolbar.items = [
            UIBarButtonItem(systemItem: .flexibleSpace),
            UIBarButtonItem(title: doneTitle, style: .prominent, target: target, action: action)
        ]
        toolbar.sizeToFit()
        return toolbar
    }

    private func update(_ textField: UITextField) {
        let displayedValue = min(max(value, range.lowerBound), range.upperBound)
        guard !textField.isFirstResponder || !(textField.text?.isEmpty ?? true) else { return }
        if Int(textField.text ?? "") != displayedValue {
            textField.text = String(displayedValue)
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: NumberPadTextField
        weak var textField: UITextField?

        var doneButton: UIBarButtonItem? {
            (textField?.inputAccessoryView as? UIToolbar)?.items?.last
        }

        init(parent: NumberPadTextField) {
            self.parent = parent
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            self.textField = textField
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            apply(textField.text, to: textField)
        }

        func textField(
            _ textField: UITextField,
            shouldChangeCharactersIn range: NSRange,
            replacementString string: String
        ) -> Bool {
            string.unicodeScalars.allSatisfy { scalar in
                (48...57).contains(scalar.value)
            }
        }

        @objc func textDidChange(_ textField: UITextField) {
            guard let text = textField.text, let parsed = Int(text) else { return }
            let clamped = min(max(parsed, parent.range.lowerBound), parent.range.upperBound)
            parent.value = clamped
            if parsed != clamped {
                textField.text = String(clamped)
            }
            textField.accessibilityValue = String(clamped)
        }

        @objc func doneTapped() {
            guard let textField else { return }
            apply(textField.text, to: textField)
            textField.resignFirstResponder()
        }

        private func apply(_ text: String?, to textField: UITextField) {
            let parsed = Int(text ?? "") ?? parent.value
            let clamped = min(max(parsed, parent.range.lowerBound), parent.range.upperBound)
            parent.value = clamped
            textField.text = String(clamped)
            textField.accessibilityValue = String(clamped)
        }
    }
}
