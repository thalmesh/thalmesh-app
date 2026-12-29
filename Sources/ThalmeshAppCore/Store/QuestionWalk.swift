import Foundation

/// Walks the user through a question one item at a time: pick options or write an own answer, skip, go
/// back, and see everything before sending.
public struct QuestionWalk: Hashable, Sendable {
    public let question: Question
    /// The item shown; `question.items.count` means the review step.
    public private(set) var step = 0
    public private(set) var picks: [Int: [Int]] = [:]
    public private(set) var ownText: [Int: String] = [:]

    public init(_ question: Question) {
        self.question = question
    }

    public var current: QuestionItem? {
        question.items.indices.contains(step) ? question.items[step] : nil
    }

    public var isReviewing: Bool { step >= question.items.count }

    /// "1 of 2" for the card's subtitle.
    public var position: String {
        String(min(step + 1, question.items.count)) + " of " + String(question.items.count)
    }

    /// Picks an option of the current item. Single choice replaces; multiple choice toggles. Clears an own text.
    public mutating func pick(_ option: Int) {
        guard let item = current, item.options.contains(where: { $0.n == option }) else {
            return
        }
        ownText[item.n] = nil
        var chosen = picks[item.n] ?? []
        if item.multiSelect {
            if let index = chosen.firstIndex(of: option) {
                chosen.remove(at: index)
            } else {
                chosen.append(option)
            }
        } else {
            chosen = [option]
        }
        picks[item.n] = chosen.isEmpty ? nil : chosen.sorted()
    }

    /// Drops the picks of the current item, as when the user turns to writing their own answer.
    public mutating func clearPicks() {
        if let item = current {
            picks[item.n] = nil
        }
    }

    /// The user's own answer to the current item instead of an option; empty clears it.
    public mutating func write(_ text: String) {
        guard let item = current else {
            return
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        ownText[item.n] = trimmed.isEmpty ? nil : trimmed
        if !trimmed.isEmpty {
            picks[item.n] = nil
        }
    }

    public func isPicked(_ option: Int) -> Bool {
        current.map { picks[$0.n]?.contains(option) == true } ?? false
    }

    /// The current item has an answer.
    public var isAnswered: Bool {
        guard let item = current else {
            return true
        }
        return picks[item.n] != nil || ownText[item.n] != nil
    }

    /// Next item, or the review after the last.
    public mutating func next() {
        step = min(step + 1, question.items.count)
    }

    /// Skips the current item: its answer is cleared.
    public mutating func skip() {
        if let item = current {
            picks[item.n] = nil
            ownText[item.n] = nil
        }
        next()
    }

    public mutating func back() {
        step = max(step - 1, 0)
    }

    /// The answer to send; at least one item must be answered.
    public var answer: QuestionAnswer? {
        guard !picks.isEmpty || !ownText.isEmpty else {
            return nil
        }
        return QuestionAnswer(question: question.id, chat: question.chat, picks: picks, ownText: ownText)
    }
}
