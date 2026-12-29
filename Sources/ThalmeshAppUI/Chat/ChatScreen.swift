import SwiftUI
import ThalmeshAppCore

/// One chat: its lines, the open card for it, and the composer. The `ChatScrollKeeper` alone decides when the
/// list moves; this view reports what happened (new lines, a card or the composer changing size, the user's
/// scrolling) and makes the move the keeper asks for.
public struct ChatScreen: View {
    private let model: AppModel
    private let chat: ChatID
    private let gate: ApprovalGate
    private let feed: ChatFeed

    @State private var keeper = ChatScrollKeeper()
    @State private var atEnd = true
    @State private var bottomHeight: CGFloat = 0
    @State private var appMoves = 0

    public init(model: AppModel, chat: ChatID, gate: ApprovalGate) {
        self.model = model
        self.chat = chat
        self.gate = gate
        feed = model.feed(chat)
    }

    public var body: some View {
        GeometryReader { screen in
            ScrollViewReader { proxy in
                ChatTranscript(feed: feed, link: model.link(for: chat), title: title)
                    .modifier(ChatScrollReporting(
                        bottomInset: Double(bottomHeight),
                        appMoves: appMoves,
                        events: events(proxy)))
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        ChatBottomBar(
                            model: model,
                            chat: chat,
                            title: title,
                            gate: gate,
                            maxCardHeight: screen.size.height * 0.5
                        ) { send($0, proxy) }
                        .measuredHeight($bottomHeight)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        jumpButton(proxy)
                    }
                    .onChange(of: feed.lines) { old, new in
                        let news = NewLines.fromThem(old: old, new: new)
                        if keeper.contentChanged(newFromThem: news) {
                            scrollToEnd(proxy)
                        }
                    }
                    .onChange(of: bottomHeight) {
                        if keeper.contentChanged() {
                            scrollToEnd(proxy)
                        }
                    }
            }
        }
        .task {
            if let link = model.link(for: chat) {
                await feed.appear(using: link)
            }
        }
        .navigationTitle(title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var title: String {
        model.summary(chat)?.title ?? (chat.session.isEmpty ? "Assistant" : chat.session.capitalized)
    }

    @ViewBuilder private func jumpButton(_ proxy: ScrollViewProxy) -> some View {
        if keeper.showsJumpButton(atEnd: atEnd) {
            JumpToEndButton(missed: keeper.missed) {
                keeper.jumpToEnd()
                scrollToEnd(proxy)
            }
            .padding(.trailing, 12)
            .padding(.bottom, bottomHeight + 8)
        }
    }

    private func events(_ proxy: ScrollViewProxy) -> ChatScrollEvents {
        ChatScrollEvents(
            userBegan: { keeper.scrollBegan() },
            userEnded: { keeper.scrollEnded(atEnd: $0) },
            position: { reached in
                if atEnd != reached {
                    atEnd = reached
                }
                // Only a list that follows its end is moved by the app; the rest is the user's.
                guard keeper.mode == .following, !reached else {
                    return
                }
                if keeper.landed(atEnd: reached) {
                    scrollToEnd(proxy)
                }
            },
            resized: {
                if keeper.contentChanged() {
                    scrollToEnd(proxy)
                }
            })
    }

    /// Whether the text went on its way: not without a link to the host.
    private func send(_ text: String, _ proxy: ScrollViewProxy) -> Bool {
        guard let link = model.link(for: chat) else {
            return false
        }
        Task {
            await feed.send(text, using: link)
        }
        if keeper.userSent() {
            scrollToEnd(proxy)
        }
        return true
    }

    /// After the layout pass that follows the change, without animation.
    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        appMoves += 1
        DispatchQueue.main.async {
            proxy.scrollTo(ChatTranscript.bottomID, anchor: .bottom)
        }
    }
}
