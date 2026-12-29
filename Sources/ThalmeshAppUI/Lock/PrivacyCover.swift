import SwiftUI

/// Hides the content in the app switcher: a plain background with a lock symbol.
public struct PrivacyCover: View {
    public init() {}

    public var body: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: 44))
            .foregroundStyle(Theme.accent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.panelQuiet.ignoresSafeArea())
            .accessibilityHidden(true)
    }
}
