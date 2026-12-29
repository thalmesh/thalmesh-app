import SwiftUI

/// The panel both cards sit in: a title and subtitle, the card's content, and the buttons. The whole card is
/// capped at `maxHeight`: the buttons keep their height (up to half the cap) and the title and content scroll
/// in the rest, so large type and a keyboard still leave the chat in view. Each part is one scroll view
/// sized to its measured content, so a part that stops fitting never rebuilds (a focused field keeps the
/// keyboard) and one that fits does not bounce.
struct CardFrame<Content: View, Actions: View>: View {
    private static var padding: CGFloat { 14 }
    private static var spacing: CGFloat { 10 }

    let title: String
    let subtitle: String
    /// "Question from Tern": what VoiceOver calls the card.
    let accessibilityName: String
    let maxHeight: CGFloat
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    @State private var topHeight: CGFloat = 0
    @State private var actionsHeight: CGFloat = 0

    var body: some View {
        let actionsShown = min(actionsHeight, maxHeight / 2)
        let room = maxHeight - 2 * Self.padding - Self.spacing - actionsShown
        VStack(alignment: .leading, spacing: Self.spacing) {
            ScrollView {
                top.measuredHeight($topHeight)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(topHeight, max(room, 0)))
            ScrollView {
                actions
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .measuredHeight($actionsHeight)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: actionsShown)
        }
        .padding(Self.padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.outline))
        .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
        .padding(.horizontal, 10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityName)
    }

    private var top: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
