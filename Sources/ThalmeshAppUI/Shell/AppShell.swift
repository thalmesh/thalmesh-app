import SwiftUI
import ThalmeshAppCore

/// The app's frame. On iOS always three tabs, Chats, Things and Hosts, so turning an iPad does not rebuild
/// the hierarchy; the Chats tab is a split view that folds into a stack on a narrow screen (Back button and
/// edge swipe). On a Mac the split view is the window: the chats list as the sidebar and the chat as its
/// detail; the hosts live in the Settings window (`HostsSettingsView`).
public struct AppShell: View {
    private let model: AppModel
    private let gate: ApprovalGate
    private let pairing: any PairingService
    private let onHostsChanged: (Int) -> Void
    private let demoHost: Binding<Bool>?
    @State private var selection: ChatID?

    /// `onHostsChanged` hears how many hosts are paired after each change in the Hosts tab. `demoHost`, when
    /// given, is the Hosts tab's "Show the demo host".
    public init(
        model: AppModel,
        gate: ApprovalGate,
        pairing: any PairingService,
        demoHost: Binding<Bool>? = nil,
        onHostsChanged: @escaping (Int) -> Void = { _ in }
    ) {
        self.model = model
        self.gate = gate
        self.pairing = pairing
        self.demoHost = demoHost
        self.onHostsChanged = onHostsChanged
    }

    public var body: some View {
        #if os(iOS)
        TabView {
            chats
                .tabItem { Label("Chats", systemImage: "bubble.left.and.bubble.right") }
            ThingsPlaceholderView()
                .tabItem { Label("Things", systemImage: "checklist") }
            HostsScreen(model: model, pairing: pairing, demoHost: demoHost, onHostsChanged: onHostsChanged)
                .tabItem { Label("Hosts", systemImage: "server.rack") }
        }
        .tint(Theme.accent)
        #else
        chats
            .tint(Theme.accent)
        #endif
    }

    private var chats: some View {
        NavigationSplitView {
            ChatsListView(model: model, selection: $selection)
                .navigationSplitViewColumnWidth(min: 240, ideal: 300)
        } detail: {
            if let selection {
                ChatScreen(model: model, chat: selection, gate: gate)
                    .id(selection)
            } else {
                ContentUnavailableView("Pick a chat", systemImage: "bubble.left.and.bubble.right")
            }
        }
        .onChange(of: model.hosts.count) {
            // A chat whose host went away (the demo host hidden, a host removed) closes.
            if let host = selection?.host, model.hosts[host] == nil {
                selection = nil
            }
        }
    }
}
