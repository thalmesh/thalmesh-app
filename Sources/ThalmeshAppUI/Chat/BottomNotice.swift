/// A sentence shown above the composer: why a send, an answer or a decision did not go through. It belongs
/// to the chat's bottom bar, not to a card, so it outlives the card a refusal settles.
struct BottomNotice: Equatable {
    static let notConnected = "Not connected."

    let text: String
    /// The id of the card it was raised for, if any.
    let card: String?

    /// What is left of this notice when the open card changes: a card that is new (not the one the notice was
    /// raised for) takes it away; no card leaves it, since a refusal settles its own card.
    func afterCardChange(to cardID: String?) -> BottomNotice? {
        guard let cardID, cardID != card else {
            return self
        }
        return nil
    }
}
