/// The user's decision on a permission request: deny (nil) or allow for a length.
public struct PermissionDecision: Hashable, Sendable {
    public let request: String
    public let chat: ChatID
    public let allow: PermissionLength?

    public init(request: String, chat: ChatID, allow: PermissionLength?) {
        self.request = request
        self.chat = chat
        self.allow = allow
    }
}
