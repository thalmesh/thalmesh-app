/// Why a chat waits on the user.
public enum WaitReason: Hashable, Sendable, Codable {
    /// It asks a question; the count is how many items it has open.
    case question(count: Int)
    /// It asks for a permission.
    case permission

    /// The number on the chat's badge.
    public var badgeCount: Int {
        switch self {
        case .question(let count):
            return max(count, 1)
        case .permission:
            return 1
        }
    }
}
