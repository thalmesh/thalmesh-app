import ThalmeshAppCore

/// The open question and permission cards of a link, by chat and then by the asking tool call's id, so two
/// nodes that use the same id never touch each other's cards.
struct MeshCards: Codable, Equatable, Sendable {
    private(set) var questions: [ChatID: [String: OpenQuestion]] = [:]
    private(set) var permissions: [ChatID: [String: PermissionRequest]] = [:]

    mutating func open(_ question: OpenQuestion) {
        let chat = question.question.chat
        permissions[chat]?[question.question.id] = nil
        questions[chat, default: [:]][question.question.id] = question
    }

    mutating func open(_ request: PermissionRequest) {
        questions[request.chat]?[request.id] = nil
        permissions[request.chat, default: [:]][request.id] = request
    }

    /// Closes the card `id` in `chat`; returns whether one was open.
    mutating func settle(_ id: String, in chat: ChatID) -> Bool {
        let question = questions[chat]?.removeValue(forKey: id)
        let request = permissions[chat]?.removeValue(forKey: id)
        if questions[chat]?.isEmpty == true {
            questions[chat] = nil
        }
        if permissions[chat]?.isEmpty == true {
            permissions[chat] = nil
        }
        return question != nil || request != nil
    }

    /// Sets why no permission card can be decided on this device, on every open one; a restored state's own
    /// reason is never trusted.
    mutating func setUnavailable(_ reason: String?) {
        for (chat, requests) in permissions {
            for id in requests.keys {
                permissions[chat]?[id]?.unavailableReason = reason
            }
        }
    }

    /// The chats with an open card.
    var chats: Set<ChatID> {
        Set(questions.keys).union(permissions.keys)
    }

    /// The ids of the open cards of `chat`.
    func ids(in chat: ChatID) -> [String] {
        Array((questions[chat] ?? [:]).keys) + Array((permissions[chat] ?? [:]).keys)
    }

    /// What `chat` waits on: a permission first, else the question items.
    func waiting(in chat: ChatID) -> WaitReason? {
        if permissions[chat]?.isEmpty == false {
            return .permission
        }
        guard let open = questions[chat], !open.isEmpty else {
            return nil
        }
        return .question(count: open.values.reduce(0) { $0 + $1.waiting })
    }

    var openQuestions: [Question] {
        questions.values.flatMap(\.values).map(\.question).sorted { $0.openedAt < $1.openedAt }
    }

    var openPermissions: [PermissionRequest] {
        permissions.values.flatMap(\.values).sorted { $0.openedAt < $1.openedAt }
    }
}
