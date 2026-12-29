import Foundation
import ThalmeshClient

/// The client's transport, reporting whether each connect and pull worked (true) or failed (false), which is
/// all the client's loop shows of its link. A cancelled call reports nothing.
struct ObservedTransport: MailboxTransport {
    let inner: any MailboxTransport
    let report: @Sendable (Bool) -> Void

    var connectedHub: URL? {
        get async { await inner.connectedHub }
    }

    func connect() async throws {
        try await observe { try await inner.connect() }
    }

    func fetch() async throws -> [InboundMail] {
        try await observe { try await inner.fetch() }
    }

    func publish(subject: String, payload: Data, msgID: String) async throws -> Bool {
        try await inner.publish(subject: subject, payload: payload, msgID: msgID)
    }

    func request(subject: String, payload: Data, timeout: TimeInterval) async throws -> Data {
        try await inner.request(subject: subject, payload: payload, timeout: timeout)
    }

    func flush() async throws {
        try await inner.flush()
    }

    func returnHome() async -> Bool {
        await inner.returnHome()
    }

    func close() async {
        await inner.close()
    }

    private func observe<T>(_ operation: () async throws -> T) async throws -> T {
        do {
            let result = try await operation()
            report(true)
            return result
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            report(false)
            throw error
        }
    }
}
