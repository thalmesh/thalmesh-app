import SwiftUI
import ThalmeshAppCore

private let demo = HostID("demo")

#Preview("Chats list, light") {
    DemoModelView { AppShell(model: $0, gate: AlwaysApprove(), pairing: DemoPairingService()) }
        .preferredColorScheme(.light)
}

#Preview("Chats list, dark") {
    DemoModelView { AppShell(model: $0, gate: AlwaysApprove(), pairing: DemoPairingService()) }
        .preferredColorScheme(.dark)
}

#Preview("Manager chat with question, light") {
    DemoModelView { model in
        NavigationStack { ChatScreen(model: model, chat: ChatID(host: demo, session: "juniper"), gate: AlwaysApprove()) }
    }
    .preferredColorScheme(.light)
}

#Preview("Manager chat with question, dark") {
    DemoModelView { model in
        NavigationStack { ChatScreen(model: model, chat: ChatID(host: demo, session: "juniper"), gate: AlwaysApprove()) }
    }
    .preferredColorScheme(.dark)
}

#Preview("Permission chat, light") {
    DemoModelView { model in
        NavigationStack { ChatScreen(model: model, chat: ChatID(host: demo, session: "tern"), gate: AlwaysApprove()) }
    }
    .preferredColorScheme(.light)
}

#Preview("Permission chat, dark") {
    DemoModelView { model in
        NavigationStack { ChatScreen(model: model, chat: ChatID(host: demo, session: "tern"), gate: AlwaysApprove()) }
    }
    .preferredColorScheme(.dark)
}

#Preview("Assistant chat, light") {
    DemoModelView { model in
        NavigationStack { ChatScreen(model: model, chat: .assistant(on: demo), gate: AlwaysApprove()) }
    }
    .preferredColorScheme(.light)
}

#Preview("Assistant chat, dark") {
    DemoModelView { model in
        NavigationStack { ChatScreen(model: model, chat: .assistant(on: demo), gate: AlwaysApprove()) }
    }
    .preferredColorScheme(.dark)
}

#Preview("First run") {
    FirstRunView(service: DemoPairingService(), resumes: false, onPaired: {}, onDemo: {})
}

#Preview("Pairing flow") {
    PairingFlowView(service: DemoPairingService()) { _ in }
}

#Preview("Hosts") {
    DemoModelView { model in
        HostsScreen(
            model: model,
            pairing: DemoPairingService(hosts: [PairedHostItem(scope: "home", address: "hub.example.net:443")]))
    }
}
