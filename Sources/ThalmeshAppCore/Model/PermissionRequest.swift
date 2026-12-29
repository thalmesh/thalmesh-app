import Foundation

/// An agent asks for a permission: what it wants to do, where, and for how long the user may allow it.
public struct PermissionRequest: Hashable, Sendable, Identifiable, Codable {
    public let id: String
    public let chat: ChatID
    public var asker: String
    /// One line, e.g. "Tern asks to run a script".
    public var title: String
    /// The command, file or action, shown verbatim.
    public var what: String
    /// Where it acts, shown verbatim.
    public var place: String
    /// It reaches outside the agent's own folders; allowing it first confirms where it reaches.
    public var outside: Bool
    /// The lengths the user may allow, shortest first. Deny is always offered.
    public var choices: [PermissionLength]
    public var openedAt: Date
    /// Set when this device cannot decide it at all (the host takes no decisions from the app yet): the card
    /// shows this sentence instead of its buttons.
    public var unavailableReason: String?

    public init(
        id: String,
        chat: ChatID,
        asker: String,
        title: String,
        what: String,
        place: String,
        outside: Bool,
        choices: [PermissionLength],
        openedAt: Date,
        unavailableReason: String? = nil
    ) {
        self.id = id
        self.chat = chat
        self.asker = asker
        self.title = title
        self.what = what
        self.place = place
        self.outside = outside
        self.choices = choices
        self.openedAt = openedAt
        self.unavailableReason = unavailableReason
    }
}
