/// The app's port to one host. The screens and stores use only this; the transport behind it (Thalmesh
/// mail, a demo host in previews and tests) is not their concern.
///
/// The host checks every answer and decision (the question still open, the option or length one it offered);
/// the app sends what the user picked.
public protocol HostLink: Sendable {
    var id: HostID { get }

    /// Starts a stream of the host's events. When this returns the stream is registered: every event after
    /// it is delivered. The first events are a snapshot (state, chats, open questions and permissions). The
    /// stream ends when the link stops.
    func events() async -> AsyncStream<HostEvent>

    /// Up to `limit` (at least 1) lines of a chat just before the line `before` (nil: the newest), oldest
    /// first. When the host does not know `before`, the page is empty and has no older lines.
    func lines(in chat: ChatID, before: LineID?, limit: Int) async throws -> LinePage

    /// Sends a line and returns when the host took it. The host's own copy comes as a `.line` event with the
    /// same id, which may arrive before this returns; a copy the host served is never replaced by a local
    /// state. Sending a line id the host already has changes nothing. Throws `SendError`.
    func send(_ line: OutgoingLine) async throws

    func answer(_ answer: QuestionAnswer) async throws

    func decide(_ decision: PermissionDecision) async throws
}
