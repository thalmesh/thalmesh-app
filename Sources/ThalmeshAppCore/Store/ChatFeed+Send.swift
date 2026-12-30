import Foundation

/// Sending. The bubble shows at once as sending; it says sent when the host's write reply comes, not when the
/// host's copy of the line comes back; that copy then takes the bubble's place, under the same id.
extension ChatFeed {
    /// Sends `text` as a new line. Returns its id; the line is on screen before the host answers.
    @discardableResult
    public func send(_ text: String, using link: HostLink) async -> LineID? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }
        let line = OutgoingLine(chat: chat, text: trimmed, writtenAt: clock())
        remember(line)
        await deliver(line, using: link)
        return line.id
    }

    /// Sends a failed or unsure line again, with the same id: a host that already has it applies it once.
    public func retry(_ id: LineID, using link: HostLink) async {
        guard let shown = lines.first(where: { $0.id == id }), shown.delivery.canRetry else {
            return
        }
        // A line from before a restart is only known as it is shown.
        let line = outgoingLine(id)
            ?? OutgoingLine(id: id, chat: chat, text: shown.parts.map(\.text).joined(), writtenAt: shown.at)
        remember(line)
        await deliver(line, using: link)
    }

    /// Takes a failed or unsure line off the screen.
    public func discard(_ id: LineID) {
        guard lines.first(where: { $0.id == id })?.delivery.canRetry == true else {
            return
        }
        forget(id)
    }

    private func deliver(_ line: OutgoingLine, using link: HostLink) async {
        show(line, .sending)
        do {
            try await link.send(line)
            show(line, .sent)
        } catch let error as SendError {
            show(line, Self.delivery(after: error))
        } catch {
            show(line, .unsure)
        }
    }

    private func show(_ line: OutgoingLine, _ delivery: Delivery) {
        merge(ChatLine(id: line.id, chat: chat, author: .me, text: line.text, at: line.writtenAt, delivery: delivery))
    }

    static func delivery(after error: SendError) -> Delivery {
        switch error {
        case .refused(let reason), .unavailable(let reason):
            return .failed(reason: reason)
        case .offline:
            return .failed(reason: "Not connected. Send it again when the host is back.")
        case .noAnswer:
            return .unsure
        }
    }
}
