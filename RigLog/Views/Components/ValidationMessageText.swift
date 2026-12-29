import SwiftUI

struct ValidationMessageText: View {
    let message: String?
    var isHint: Bool = false

    var body: some View {
        if let message, !message.isEmpty {
            Text(message)
                .font(.caption)
                .foregroundStyle(isHint ? Color.secondary : Color.red)
        }
    }
}
