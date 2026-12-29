import SwiftUI

/// The buttons of the cards: one primary, secondary ones, and a destructive one. 44 pt high at least.
struct CardButtonStyle: ButtonStyle {
    let kind: CardButtonKind

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14)
        return configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: Theme.target)
            .background(background, in: shape)
            .overlay {
                if kind == .destructive {
                    shape.strokeBorder(Theme.outline)
                }
            }
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(shape)
    }

    private var foreground: Color {
        switch kind {
        case .primary:
            return Theme.onAccent
        case .secondary:
            return .primary
        case .destructive:
            return Theme.problem
        }
    }

    private var background: Color {
        switch kind {
        case .primary:
            return Theme.accent
        case .secondary:
            return Theme.panelQuiet
        case .destructive:
            return .clear
        }
    }
}
