import ThalmeshAppCore

/// Which changes of a chat's lines count as new lines from the other side (for the jump-down button's count).
enum NewLines {
    /// Lines in `new` that were not in `old`, are from them, and are not older than the first line of `old`:
    /// older lines that "Load earlier" brought in are not news.
    static func fromThem(old: [ChatLine], new: [ChatLine]) -> Int {
        let known = Set(old.map(\.id))
        let first = old.first?.at
        return new.filter { line in
            guard line.author == .them, !known.contains(line.id) else {
                return false
            }
            return first.map { line.at >= $0 } ?? true
        }
        .count
    }
}
