import SwiftUI
import UIKit

struct LabeledInputField: View {
    let label: String
    @Binding var text: String
    var prompt: String = ""
    var keyboardType: UIKeyboardType = .default
    var autocapitalization: TextInputAutocapitalization = .sentences

    var body: some View {
        LabeledContent(label) {
            TextField(prompt, text: $text)
                .multilineTextAlignment(.trailing)
                .keyboardType(keyboardType)
                .textInputAutocapitalization(autocapitalization)
        }
    }
}

enum FormValidationDisplay {
    static func message(
        for outcome: InputValidator.Outcome,
        value: String,
        required: Bool,
        touched: Bool,
        submitted: Bool
    ) -> String? {
        guard !outcome.isValid else { return nil }
        if required && InputValidator.trimmed(value).isEmpty {
            return (touched || submitted) ? outcome.message : nil
        }
        return outcome.message
    }

    static func message(
        for outcome: InputValidator.Outcome,
        submitted: Bool,
        touched: Bool = false
    ) -> String? {
        guard !outcome.isValid else { return nil }
        return (touched || submitted) ? outcome.message : nil
    }
}
