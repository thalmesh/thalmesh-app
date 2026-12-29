import Foundation
import Testing
import ThalmeshAppCore
@testable import ThalmeshAppUI

@MainActor
@Suite struct PairedHostStatusTests {
    private let now = Date(timeIntervalSince1970: 100_000)
    private let model = AppModel(cache: MemoryLineCache())
    private let item = PairedHostItem(scope: "scope-a", address: "hub.example.net:443")

    @Test func aHostThatIsNotConnectedSaysSo() {
        #expect(PairedHostStatus.text(item, in: model, now: now) == "Paired · not connected yet")
        #expect(PairedHostStatus.dot(item, in: model) == nil)
    }

    @Test func aConnectedHostShowsItsLiveState() {
        model.connect(
            ScriptedLink(id: HostID("scope-a")),
            summary: HostSummary(id: HostID("scope-a"), name: "scope-a", detail: "", state: .connecting))
        #expect(PairedHostStatus.text(item, in: model, now: now) == "Connecting")
        #expect(PairedHostStatus.dot(item, in: model) != nil)
    }

    @Test func theHostsNoticeFollowsTheState() {
        model.setNotice("Cannot connect: no hub CA.", for: HostID("scope-a"))
        #expect(PairedHostStatus.text(item, in: model, now: now) == "Paired · not connected yet · Cannot connect: no hub CA.")
    }

    @Test func aPairedHostIsListedOnceAndAConnectedOneWithoutPairingStays() {
        for id in ["scope-a", "demo"] {
            model.connect(
                ScriptedLink(id: HostID(id)),
                summary: HostSummary(id: HostID(id), name: id, detail: "", state: .connecting))
        }
        #expect(PairedHostStatus.unpaired(model, paired: [item]).map(\.name) == ["demo"])
    }
}

private struct ScriptedLink: HostLink {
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
