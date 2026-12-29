import ThalmeshAppCore

/// The card a chat shows above its composer. A permission request comes before a question: it blocks an
/// agent that is already running, and denying it is one tap.
enum OpenCard: Hashable {
    case permission(PermissionRequest)
    case question(Question)

    /// The first open permission request, else the first open question, else none.
    static func first(permissions: [PermissionRequest], questions: [Question]) -> OpenCard? {
        if let request = permissions.first {
            return .permission(request)
        }
        if let question = questions.first {
            return .question(question)
        }
        return nil
    }

    /// Identifies the card, so its state starts over when another one takes its place.
    var id: String {
        switch self {
        case .permission(let request):
            return "p-" + request.id
        case .question(let question):
            return "q-" + question.id
        }
    }
}
