import SwiftUI

/// Covers the whole app while it is locked. The Unlock button calls `unlock`; the app removes the cover when
/// that returns true.
public struct LockCover: View {
    private let unlock: () async -> Bool
    @State private var working = false

    public init(unlock: @escaping () async -> Bool) {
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
