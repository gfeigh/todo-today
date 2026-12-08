import SwiftUI

struct Toast: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
}

/// A short message that drops in from the top of the screen.
struct ToastView: View {
    let toast: Toast
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title).font(.headline)
                Text(toast.message).font(.subheadline).opacity(0.85)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .padding(6)
            }
            .accessibilityLabel("Dismiss")
        }
        .foregroundStyle(Theme.bg)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .frame(maxWidth: 440)
        .background(Theme.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Theme.purple.opacity(0.35), radius: 18, y: 8)
        .accessibilityElement(children: .combine)
    }
}
