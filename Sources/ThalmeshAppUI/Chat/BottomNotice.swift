/// A sentence shown above the composer: why a send, an answer or a decision did not go through. It belongs
/// to the chat's bottom bar, not to a card, so it outlives the card a refusal settles.
struct BottomNotice: Equatable {
    static let notConnected = "Not connected."

    let text: String
    /// The id of the card it was raised for, if any.
    let card: String?
    /// The cards open in the chat when it was raised: one of them coming up next is not news.
    var known: Set<String> = []

    /// What is left of this notice when the open card changes: a card that opened after the notice was raised
    /// takes it away; no card, the card it was raised for, or a card that was already waiting leaves it.
    func afterCardChange(to cardID: String?) -> BottomNotice? {
        guard let cardID, cardID != card, !known.contains(cardID) else {
            return self
        }
        return nil
    }
}
