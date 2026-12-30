import ThalmeshAppCore

/// The lines a link has seen, per chat, oldest first and at most `cap` per chat. An id index keeps appending
/// cheap; only a line that replaces another one is looked for.
struct MeshHistory: Codable, Equatable, Sendable {
    /// The most lines kept per chat; the app's line cache keeps older ones.
    static let cap = 500

    private(set) var lines: [ChatID: [ChatLine]] = [:]
    private var ids: [ChatID: Set<LineID>] = [:]

    /// Keeps `line`; a line with a known id replaces it, unless that one has another author (a node never
    /// overwrites the user's line). Returns whether it was kept.
    @discardableResult
    mutating func record(_ line: ChatLine) -> Bool {
        var chatLines = lines[line.chat] ?? []
        if ids[line.chat]?.contains(line.id) == true,
           let index = chatLines.lastIndex(where: { $0.id == line.id }) {
            guard chatLines[index].author == line.author else {
                return false
            }
            chatLines[index] = line
        } else {
            chatLines.append(line)
            ids[line.chat, default: []].insert(line.id)
            if chatLines.count > Self.cap {
                let dropped = chatLines.prefix(chatLines.count - Self.cap)
                ids[line.chat]?.subtract(dropped.map(\.id))
                chatLines.removeFirst(dropped.count)
            }
        }
        lines[line.chat] = chatLines
        return true
    }

    mutating func drop(_ chat: ChatID) {
        lines[chat] = nil
        ids[chat] = nil
    }

    /// The line with this id, if it is still kept.
    func line(_ id: LineID, in chat: ChatID) -> ChatLine? {
        guard ids[chat]?.contains(id) == true else {
            return nil
        }
        return lines[chat]?.last { $0.id == id }
    }

    /// Forgets one line.
    mutating func remove(_ id: LineID, in chat: ChatID) {
        guard ids[chat]?.remove(id) != nil else {
            return
        }
        lines[chat]?.removeAll { $0.id == id }
    }

    /// For a restart: the app ended while these lines were on their way to the outbox, so whether it took them
    /// is not known.
    mutating func endSending() {
        for (chat, chatLines) in lines where chatLines.contains(where: { $0.delivery == .sending }) {
            lines[chat] = chatLines.map { line in
                var line = line
                if line.delivery == .sending {
                    line.delivery = .unsure
                }
                return line
            }
        }
    }

    /// Up to `limit` lines just before `before` (nil: the newest), oldest first.
    func page(_ chat: ChatID, before: LineID?, limit: Int) -> LinePage {
        let all = lines[chat] ?? []
        var end = all.count
        if let before {
            guard let index = all.firstIndex(where: { $0.id == before }) else {
                return LinePage(lines: [], hasOlder: false)
            }
            end = index
        }
        let start = max(0, end - max(limit, 1))
        return LinePage(lines: Array(all[start..<end]), hasOlder: start > 0)
    }

    /// The ids of the user's own lines, which the outbox took.
    var ownIDs: Set<LineID> {
        let own = lines.values.flatMap { $0 }.filter { $0.author == .me }
        return Set(own.filter { $0.delivery == .sent || $0.delivery == .served }.map(\.id))
    }
}
