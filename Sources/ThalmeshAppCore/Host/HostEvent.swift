/// What a host tells the app while it is connected.
public enum HostEvent: Hashable, Sendable {
    case state(HostState)
    /// The whole list of the host's chats (it is short).
    case chats([ChatSummary])
    /// A new or changed line; a line with a known id replaces the one shown.
    case line(ChatLine)
    case questionOpened(Question)
    case permissionOpened(PermissionRequest)
    /// A question or permission request was answered (anywhere) or withdrawn.
    case settled(id: String, chat: ChatID)
}
