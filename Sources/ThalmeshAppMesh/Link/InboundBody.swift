import ThalmeshMessaging

/// One body that arrived, and where the link says whether it kept it: false when what it changed could not be
/// saved.
public struct InboundBody: Sendable {
    /// The verified, opened body.
    public let body: TMBody
    /// Called once, after the link is done with the body.
    public let settle: @Sendable (_ kept: Bool) -> Void

    public init(body: TMBody, settle: @escaping @Sendable (_ kept: Bool) -> Void = { _ in }) {
        self.body = body
        self.settle = settle
    }
}
