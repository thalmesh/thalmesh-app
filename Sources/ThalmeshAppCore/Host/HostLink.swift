/// The app's port to one host. The screens and stores use only this; the transport behind it (Thalmesh
/// mail, a demo host in previews and tests) is not their concern.
public protocol HostLink: Sendable {
    var id: HostID { get }

    /// Events from the host, until the stream ends with the link.
    func events() -> AsyncStream<HostEvent>

    /// The newest `limit` lines of a chat before `before` (nil: the newest), oldest first.
    func lines(in chat: ChatID, before: LineID?, limit: Int) async throws -> LinePage

    /// Sends a line. Returns when the host took it; the served copy comes later as a `.line` event with the
    /// same id. Throws `SendError`.
    func send(_ line: OutgoingLine) async throws

    func answer(_ answer: QuestionAnswer) async throws

    func decide(_ decision: PermissionDecision) async throws
}
