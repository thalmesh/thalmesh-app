import SwiftUI
import ThalmeshAppCore

/// The lines of a chat, oldest at the top, with a pill where the day changes, "Load earlier" at the top while
/// the host has more, and a marker at the very end that the screen scrolls to.
struct ChatTranscript: View {
    static let bottomID = "chat-bottom"

    let feed: ChatFeed
    let link: HostLink?
    /// Who the other side is; read out before their lines.
    let title: String

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                if let error = feed.readError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(Theme.attention)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.panelQuiet, in: RoundedRectangle(cornerRadius: 12))
                }
                if feed.hasOlder {
                    Button("Load earlier") {
                        guard let link else {
                            return
                        }
                        Task { await feed.readOlder(using: link) }
                    }
                    .buttonStyle(CardButtonStyle(kind: .secondary))
                    .frame(maxWidth: 240)
                }
                lineViews
                endMarker
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: EndMarkerKey.self,
                        value: EndMarkerKey.Value(contentHeight: Double(proxy.size.height)))
                }
            }
        }
        .coordinateSpace(name: ChatScrollMetrics.space)
        .modifier(InitialBottomAnchor())
    }

    private var lineViews: some View {
        let now = Date()
        return ForEach(Array(feed.lines.enumerated()), id: \.element.id) { index, line in
            if index == 0 || !Calendar.current.isDate(feed.lines[index - 1].at, inSameDayAs: line.at) {
                DayPill(text: ChatTime.dayLabel(for: line.at, now: now))
            }
            ChatLineView(
                line: line,
                speaker: title,
                retry: {
                    guard let link else {
                        return
                    }
                    Task { await feed.retry(line.id, using: link) }
                },
                remove: { feed.discard(line.id) })
        }
    }

    private var endMarker: some View {
        Color.clear
            .frame(height: 1)
            .id(Self.bottomID)
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: EndMarkerKey.self,
                        value: EndMarkerKey.Value(
                            endMaxY: Double(proxy.frame(in: .named(ChatScrollMetrics.space)).maxY)))
                }
            }
    }
}
