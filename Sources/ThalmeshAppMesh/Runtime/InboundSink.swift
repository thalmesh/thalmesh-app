import ThalmeshClient
import ThalmeshMessaging

/// The receiver's delivery sink: hands each verified body on to the session's `inbound()` stream. The link
/// copes with a body delivered twice (a repeated line replaces itself, a repeated card reopens the same card).
struct InboundSink: DeliverySink {
    let continuation: AsyncStream<TMBody>.Continuation

    func deliver(_ delivery: Delivery) async {
        continuation.yield(delivery.body)
    }
}
