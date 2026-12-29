/// Answering questions and permission requests. A card goes away when the host took the answer; when the host
/// refuses (it was answered elsewhere, or withdrawn) it goes away too and the reason is returned for a notice.
/// When the host cannot take answers at all (`SendError.unavailable`) the card stays and the reason is returned.
extension AppModel {
    /// Sends an answer. Returns nil when the host took it, else a sentence for the user.
    public func answer(_ answer: QuestionAnswer) async -> String? {
        guard let link = link(for: answer.chat) else {
            return "This host is not connected."
        }
        do {
            try await link.answer(answer)
            apply(.settled(id: answer.question, chat: answer.chat), from: answer.chat.host)
            return nil
        } catch {
            return settleOnRefusal(error, id: answer.question, chat: answer.chat)
        }
    }

    /// Sends a permission decision. Returns nil when the host took it, else a sentence for the user.
    public func decide(_ decision: PermissionDecision) async -> String? {
        guard let link = link(for: decision.chat) else {
            return "This host is not connected."
        }
        do {
            try await link.decide(decision)
            apply(.settled(id: decision.request, chat: decision.chat), from: decision.chat.host)
            return nil
        } catch {
            return settleOnRefusal(error, id: decision.request, chat: decision.chat)
        }
    }

    private func settleOnRefusal(_ error: Error, id: String, chat: ChatID) -> String {
        switch error as? SendError {
        case .refused(let reason):
            apply(.settled(id: id, chat: chat), from: chat.host)
            return reason
        case .unavailable(let reason):
            return reason
        case .offline:
            return "Not connected. Try again when the host is back."
        case .noAnswer, nil:
            return "No answer from the host. Try again; it is applied once."
        }
    }
}
