import SwiftUI
import ThalmeshAppCore

/// The chats of all hosts: the assistant first, then what waits on the user, then the rest. Empty sections
/// are not shown. Choosing a row sets `selection`; the shell decides how that opens the chat.
public struct ChatsListView: View {
    private let model: AppModel
    @Binding private var selection: ChatID?

    public init(model: AppModel, selection: Binding<ChatID?>) {
        self.model = model
        _selection = selection
    }

    public var body: some View {
        let sections = model.sections
        let now = Date()
        List(selection: $selection) {
            if !sections.assistant.isEmpty {
                Section { rows(sections.assistant, now) }
            }
            if !sections.waiting.isEmpty {
                Section("Waiting on you") { rows(sections.waiting, now) }
            }
            if !sections.earlier.isEmpty {
                Section("Earlier") { rows(sections.earlier, now) }
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.sidebar)
        #endif
        .navigationTitle("Chats")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                HostsPill(online: model.onlineHosts)
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
    }

    private func rows(_ chats: [ChatSummary], _ now: Date) -> some View {
        ForEach(chats) { chat in
            ChatRow(chat: chat, now: now)
                .tag(chat.id)
                .accessibilityAddTraits(.isButton)
        }
    }
}
