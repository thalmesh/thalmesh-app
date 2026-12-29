/// The user's answer to a question: per item the picked options or an own text. An item with neither was
/// skipped.
public struct QuestionAnswer: Hashable, Sendable {
    public let question: String
    public let chat: ChatID
    /// Item number to the picked option numbers.
    public var picks: [Int: [Int]]
    /// Item number to the user's own words.
    public var ownText: [Int: String]

    public init(question: String, chat: ChatID, picks: [Int: [Int]] = [:], ownText: [Int: String] = [:]) {
        self.question = question
        self.chat = chat
        self.picks = picks
        self.ownText = ownText
    }
}
