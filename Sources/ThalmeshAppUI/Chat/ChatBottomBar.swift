import SwiftUI
import ThalmeshAppCore

/// What sits under the chat: the open card for this chat, if any, then a notice, then the composer. One view,
/// so the composer and the card are measured together, and the composer is always there. It also owns what
/// must outlive a card: the notice, and the question walks.
struct ChatBottomBar: View {
    let model: AppModel
    let chat: ChatID
    let title: String
    let gate: ApprovalGate
    /// The most height the card may take, whole.
    let maxCardHeight: CGFloat
    /// Returns whether the text went on its way.
    let onSend: (String) -> Bool

    @State private var notice: BottomNotice?
    @State private var walks = QuestionWalkTable()

    var body: some View {
        let card = OpenCard.first(
            permissions: model.permissions[chat] ?? [],
            questions: model.questions[chat] ?? [])
        VStack(spacing: 8) {
            if let card {
                cardView(card)
                    .id(card.id)
                    .simultaneousGesture(TapGesture().onEnded { notice = nil })
            }
            if let notice {
                Text(notice.text)
                    .font(.footnote)
                    .foregroundStyle(Theme.attention)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
            }
            ChatComposer(title: title, onSend: send)
        }
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(.bar)
        .onChange(of: card?.id) { _, new in
            notice = notice?.afterCardChange(to: new)
        }
        .onChange(of: model.questions[chat] ?? []) { _, open in
            walks.keep(open)
        }
        .onChange(of: model.link(for: chat) != nil) { _, connected in
            if connected && notice?.text == BottomNotice.notConnected {
                notice = nil
            }
        }
        .onChange(of: notice) { _, new in
            if let new {
                AccessibilityNotification.Announcement(new.text).post()
            }
        }
    }

    @ViewBuilder private func cardView(_ card: OpenCard) -> some View {
        switch card {
        case .permission(let request):
            PermissionCardView(
                request: request,
                model: model,
                gate: gate,
                maxHeight: maxCardHeight
            ) { raise($0, for: card.id) }
        case .question(let question):
            QuestionCardView(
                question: question,
                model: model,
                walk: Binding(
                    get: { walks.walk(for: question) },
                    set: { walks.store($0) }),
                maxHeight: maxCardHeight
            ) { raise($0, for: card.id) }
        }
    }

    /// Raises a notice for a card; the cards still open now are not news when they come up.
    private func raise(_ text: String, for card: String) {
        let open = (model.permissions[chat] ?? []).map(\.id) + (model.questions[chat] ?? []).map(\.id)
        notice = BottomNotice(text: text, card: card, known: Set(open))
    }

    private func send(_ text: String) -> Bool {
        notice = nil
        let sent = onSend(text)
        if !sent {
            notice = BottomNotice(text: BottomNotice.notConnected, card: nil)
        }
        return sent
    }
}
