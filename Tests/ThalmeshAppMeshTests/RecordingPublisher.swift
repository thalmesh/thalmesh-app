import Foundation
import ThalmeshIdentity
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// Records what is published; it can fail once or hold the publish until released.
actor RecordingPublisher: AsyncEpochKeyPublisher {
    private(set) var count = 0
    private var failing = false
    private var holding = false
    private var held: CheckedContinuation<Void, Never>?

    func publish(_ record: TMSignedRecord) async throws {
        count += 1
        if failing {
            failing = false
            throw CancellationError()
        }
        if holding {
            await withCheckedContinuation { held = $0 }
        }
    }

    func failNext() {
        failing = true
    }

    func hold() {
        holding = true
    }

    func release() {
        holding = false
        held?.resume()
        held = nil
    }
}
