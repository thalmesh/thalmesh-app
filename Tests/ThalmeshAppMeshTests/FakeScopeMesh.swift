import Foundation
import ThalmeshAppCore
@testable import ThalmeshAppMesh

/// Records what the keeper and the pairing service did, in order, across all fakes.
final class CallLog: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []

    var calls: [String] { lock.withLock { items } }

    func add(_ call: String) {
        lock.withLock { items.append(call) }
    }
}

/// A link that does nothing; its stream ends at once.
struct IdleLink: HostLink {
    let id: HostID

    func events() async -> AsyncStream<HostEvent> {
        AsyncStream { $0.finish() }
    }

    func lines(in chat: ChatID, before: LineID?, limit: Int) async throws -> LinePage {
        LinePage(lines: [], hasOlder: false)
    }

    func send(_ line: OutgoingLine) async throws {}
    func answer(_ answer: QuestionAnswer) async throws {}
    func decide(_ decision: PermissionDecision) async throws {}
}

/// A mesh that only writes its calls into the log.
struct FakeScopeMesh: ScopeMesh {
    let scope: String
    let log: CallLog
    var recovered = false

    var link: any HostLink { IdleLink(id: HostID(scope)) }

    func start() async { log.add("start \(scope)") }
    func suspend() async { log.add("suspend \(scope)") }
    func resume() async { log.add("resume \(scope)") }
    func stop() async { log.add("stop \(scope)") }
}

/// A maker of fake meshes; the scopes in `failing` throw `MeshRuntimeError.noHubCA`.
struct FakeMeshMaker: ScopeMeshMaker {
    let log: CallLog
    var failing: Set<String> = []
    var recovered: Set<String> = []

    func makeMesh(for scope: PairedScope) async throws -> any ScopeMesh {
        log.add("make \(scope.scope)")
        if failing.contains(scope.scope) {
            throw MeshRuntimeError.noHubCA
        }
        return FakeScopeMesh(scope: scope.scope, log: log, recovered: recovered.contains(scope.scope))
    }

    func deleteFiles(of scope: String) throws {
        log.add("files \(scope)")
    }
}
