import SwiftUI
import ThalmeshAppCore

private let demo = HostID("demo")

#Preview("Chats list, light") {
    DemoModelView { AppShell(model: $0, gate: AlwaysApprove()) }
        .preferredColorScheme(.light)
}

#Preview("Chats list, dark") {
    DemoModelView { AppShell(model: $0, gate: AlwaysApprove()) }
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
