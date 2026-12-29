import SwiftUI

/// Covers the whole app while it is locked. The Unlock button calls `unlock`; the app removes the cover when
/// that succeeds. When it did not, `message` says why, and Unlock can be tapped again.
public struct LockCover: View {
    private let message: String?
    private let unlock: () async -> Bool
    @State private var working = false

    public init(message: String? = nil, unlock: @escaping () async -> Bool) {
        self.message = message
        self.unlock = unlock
    }

    public var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.fill")
                .font(.system(size: 44))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            Text("Unlock to see your chats.")
                .font(.headline)
                .multilineTextAlignment(.center)
            if let message {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("lock-message")
            }
            Button("Unlock") {
                working = true
                Task {
                    _ = await unlock()
                    working = false
                }
            }
            .buttonStyle(CardButtonStyle(kind: .primary))
            .frame(maxWidth: 240)
            .disabled(working)
            .accessibilityIdentifier("unlock")
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.panelQuiet.ignoresSafeArea())
    }
}
