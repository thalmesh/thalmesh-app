/// The walks of the open questions of one chat, by question id, so a walk survives the card being replaced
/// (a permission request comes first) and starts over when the host sends the same id with other items.
public struct QuestionWalkTable: Equatable, Sendable {
    private var walks: [String: QuestionWalk] = [:]

    public init() {}

    /// The walk for `question`: the one kept for it, else a new one (also when the kept one was for an
    /// older version of the question).
    public func walk(for question: Question) -> QuestionWalk {
        if let kept = walks[question.id], kept.question == question {
            return kept
        }
        return QuestionWalk(question)
    }

    public mutating func store(_ walk: QuestionWalk) {
        walks[walk.question.id] = walk
    }

    /// Forgets the walks of questions that are no longer open.
    public mutating func keep(_ open: [Question]) {
        let ids = Set(open.map(\.id))
        walks = walks.filter { ids.contains($0.key) }
    }
}
