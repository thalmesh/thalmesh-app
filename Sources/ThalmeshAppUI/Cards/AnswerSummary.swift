import ThalmeshAppCore

/// The words of the question card's review step.
enum AnswerSummary {
    /// The answer to one item: the picked options, the user's own words, or "Skipped".
    static func text(for item: QuestionItem, in walk: QuestionWalk) -> String {
        if let own = walk.ownText[item.n] {
            return own
        }
        let picked = (walk.picks[item.n] ?? []).compactMap { number in
            item.options.first { $0.n == number }?.label
        }
        return picked.isEmpty ? "Skipped" : picked.joined(separator: ", ")
    }
}
