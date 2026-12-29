/// The gate until the Face ID one exists: confirms everything.
public struct AlwaysApprove: ApprovalGate {
    public init() {}

    public func confirm(reason: String, twice: Bool) async -> Bool {
        true
    }
}
