import ThalmeshAppCore

/// An open question and how many items it waits on, which is the host's count when the text is withheld.
struct OpenQuestion: Codable, Equatable, Sendable {
    var question: Question
    var waiting: Int
}
