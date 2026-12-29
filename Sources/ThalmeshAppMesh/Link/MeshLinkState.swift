import ThalmeshAppCore

/// What a mesh link knows, to save and to start a new link from: the mesh brings only new mail, so a restarted
/// link would otherwise have no chats until the next full snapshot, and never see cards that are still open.
/// `MeshLinkStateFile` saves it after each message that changed it.
public struct MeshLinkState: Codable, Equatable, Sendable {
    /// The format of saved states; a saved state of another version is not restored.
    static let currentVersion = 1

    /// The format this state was saved in.
    var version: Int
    /// Each node's chats, in the order of its last snapshot.
    var chatsByNode: [String: [ChatSummary]]
    var cards: MeshCards
    var history: MeshHistory

    /// Nothing known yet.
    public init() {
        self.init(chatsByNode: [:], cards: MeshCards(), history: MeshHistory())
    }

    init(chatsByNode: [String: [ChatSummary]], cards: MeshCards, history: MeshHistory) {
        self.version = Self.currentVersion
        self.chatsByNode = chatsByNode
        self.cards = cards
        self.history = history
    }
}
