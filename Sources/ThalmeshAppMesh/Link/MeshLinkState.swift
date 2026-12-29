import ThalmeshAppCore

/// What a mesh link knows, to save and to start a new link from: the mesh brings only new mail, so a restarted
/// link would otherwise have no chats until the next full snapshot, and never see cards that are still open.
/// Saving it (for example when the app goes to the background) is the app's job.
public struct MeshLinkState: Codable, Equatable, Sendable {
    /// Each node's chats, in the order of its last snapshot.
    var chatsByNode: [String: [ChatSummary]]
    var cards: MeshCards
    var history: MeshHistory

    /// Nothing known yet.
    public init() {
        self.init(chatsByNode: [:], cards: MeshCards(), history: MeshHistory())
    }

    init(chatsByNode: [String: [ChatSummary]], cards: MeshCards, history: MeshHistory) {
        self.chatsByNode = chatsByNode
        self.cards = cards
        self.history = history
    }
}
