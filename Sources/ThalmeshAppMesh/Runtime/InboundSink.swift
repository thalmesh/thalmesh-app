import Foundation
import ThalmeshClient
import ThalmeshMessaging

/// The receiver's delivery sink: hands each verified body on to the session's `inbound()` stream and returns only
/// once the link says it kept it. It throws when the link could not, or when the runtime ends first, so the
/// receiver hands the body over again after the next start. The link copes with a body delivered twice (a
/// repeated line replaces itself, a repeated card reopens the same card).
final class InboundSink: DeliverySink, @unchecked Sendable {
    /// The link did not keep the body.
    struct NotKept: Error {}

    private let continuation: AsyncStream<InboundBody>.Continuation
    private let lock = NSLock()
    private var waiting: [UUID: CheckedContinuation<Void, any Error>] = [:]
    private var closed = false

    init(continuation: AsyncStream<InboundBody>.Continuation) {
        self.continuation = continuation
    }

    func deliver(_ delivery: Delivery) async throws {
        let id = UUID()
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in
            let open = lock.withLock {
                if !closed {
                    waiting[id] = done
                }
                return !closed
            }
            guard open else {
                done.resume(throwing: NotKept())
                return
            }
            continuation.yield(InboundBody(body: delivery.body, settle: { [weak self] in self?.settle(id, kept: $0) }))
        }
    }

    /// Fails what still waits and everything after: nothing more will be kept.
    func close() {
        let left = lock.withLock {
            closed = true
            defer { waiting = [:] }
            return Array(waiting.values)
        }
        left.forEach { $0.resume(throwing: NotKept()) }
    }

    private func settle(_ id: UUID, kept: Bool) {
        guard let done = lock.withLock({ waiting.removeValue(forKey: id) }) else {
            return
        }
        if kept {
            done.resume()
        } else {
            done.resume(throwing: NotKept())
        }
    }
}
