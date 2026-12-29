import Foundation
import Testing
import ThalmeshAppCore
import ThalmeshIdentity
@testable import ThalmeshAppMesh

/// The screens' pairing service over the pairing core, with the test approver on the other side.
@Suite struct MeshPairingServiceTests {
    private let store = InMemorySecretStore()
    private let approver: TestApprover
    private let host = PairedHostItem(scope: "scope-a", address: "hub-a.invalid:443")

    init() throws {
        approver = try TestApprover()
    }

    private func service() -> MeshPairingService {
        MeshPairingService(store: store, pictures: MemoryAssistantPictureStore(), useSecureEnclave: false)
    }

    /// Starts a pairing and answers the approver's challenge; returns the approval and what the device showed.
    private func reveal(
        _ service: MeshPairingService,
        approver: TestApprover? = nil
    ) async throws -> (approval: Approval, request: String, code: String) {
        let approver = approver ?? self.approver
        let commitment = try await service.start(scope: "scope-a", node: "app-1")
        let approval = try approver.begin(commitmentText: commitment)
        let shown = try await service.reveal(challenge: try approval.challengeText)
        return (approval, shown.request, shown.code)
    }

    @Test func pairsAndListsTheHost() async throws {
        let service = service()
        #expect(!service.isHardwareBacked)
        let shown = try await reveal(service)
        let finished = try approver.finish(shown.approval, requestText: shown.request)
        #expect(shown.code == finished.sas)

        #expect(try await service.complete(bundle: finished.bundle) == host)
        #expect(try await service.pairedHosts() == [host])
        #expect(try await service.pending() == nil)
    }

    @Test func aBundleWithAHubCAPinsIt() async throws {
        let approver = try TestApprover(hubCAPem: HubCAFixture.pem)
        let service = service()
        let shown = try await reveal(service, approver: approver)
        let bundle = try approver.finish(shown.approval, requestText: shown.request).bundle

        let item = try await service.complete(bundle: bundle)
        #expect(item.hasHubCA)
        #expect(item.hubCAText == "Hub CA pinned")
        #expect(try await service.pairedHosts().map(\.hasHubCA) == [true])
        #expect(try PairedScopeStore(store: store).scope("scope-a")?.hubCAPem == HubCAFixture.pem)
    }

    @Test func aBundleWithoutAHubCAPinsNone() async throws {
        let service = service()
        let shown = try await reveal(service)
        _ = try await service.complete(bundle: try approver.finish(shown.approval, requestText: shown.request).bundle)
        let listed = try await service.pairedHosts()
        #expect(listed.map(\.hasHubCA) == [false])
        #expect(listed.first?.hubCAText == "No hub CA in the bundle")
    }

    @Test func aScopeSavedWithoutTheCAFieldIsListedWithoutOne() async throws {
        let old = #"[{"scope":"scope-a","rootPublicKey":"","nodeID":"n","mailbox":"m","natsUser":"U","hubs":[]}]"#
        try store.set(Data(old.utf8), for: SecretKeys.pairedScopes)
        #expect(try await service().pairedHosts() == [PairedHostItem(scope: "scope-a", address: "", hasHubCA: false)])
    }

    @Test func pendingResumesTheNewestPairingAndSkipsAnUnreadableOne() async throws {
        let identity = DeviceIdentity(store: store, useSecureEnclave: false)
        _ = try PairingSession.start(
            scope: "scope-b", nodeID: "app-1", store: store, identity: identity, now: .now.addingTimeInterval(-60))
        let newest = try PairingSession.start(scope: "scope-a", nodeID: "app-1", store: store, identity: identity)
        try store.set(Data("not json".utf8), for: SecretKeys.pending("scope-c"))
        #expect(try await service().pending() == .commitment(scope: "scope-a", text: newest.commitmentText))
    }

    @Test func startingAnotherScopeCancelsThePairingInProgress() async throws {
        let service = service()
        _ = try await service.start(scope: "scope-b", node: "app-1")
        _ = try await service.start(scope: "scope-a", node: "app-1")
        #expect(try store.data(for: SecretKeys.pending("scope-b")) == nil)
        #expect(try store.data(for: SecretKeys.identity("scope-b")) == nil)
    }

    @Test func removeForgetsTheHostAndItsKeys() async throws {
        let service = service()
        let shown = try await reveal(service)
        _ = try await service.complete(bundle: try approver.finish(shown.approval, requestText: shown.request).bundle)
        try await service.remove(scope: "scope-a")
        #expect(try await service.pairedHosts().isEmpty)
        #expect(store.keys() == [SecretKeys.pairedScopes], "only the empty list is left")
    }

    @Test func removeForgetsTheHostsAssistantPicture() async throws {
        let pictures = MemoryAssistantPictureStore()
        let service = MeshPairingService(store: store, pictures: pictures, useSecureEnclave: false)
        let shown = try await reveal(service)
        _ = try await service.complete(bundle: try approver.finish(shown.approval, requestText: shown.request).bundle)
        let picture = try AssistantPicture(Data([0xFF, 0xD8, 0xFF, 0xE0]))
        pictures.set(picture, forScope: "scope-a")
        pictures.set(picture, forScope: "scope-b")

        try await service.remove(scope: "scope-a")
        #expect(pictures.picture(forScope: "scope-a") == nil)
        #expect(pictures.picture(forScope: "scope-b") == picture, "another scope's picture stays")
    }

    @Test func aRestartResumesAtTheCommitment() async throws {
        let commitment = try await service().start(scope: "scope-a", node: "app-1")
        let restarted = service()
        #expect(try await restarted.pending() == .commitment(scope: "scope-a", text: commitment))

        let approval = try approver.begin(commitmentText: commitment)
        let shown = try await restarted.reveal(challenge: try approval.challengeText)
        let bundle = try approver.finish(approval, requestText: shown.request).bundle
        #expect(try await restarted.complete(bundle: bundle) == host)
    }

    @Test func aRestartResumesAtTheCode() async throws {
        let shown = try await reveal(service())
        let restarted = service()
        #expect(try await restarted.pending() == .code(scope: "scope-a", request: shown.request, code: shown.code))

        let bundle = try approver.finish(shown.approval, requestText: shown.request).bundle
        #expect(try await restarted.complete(bundle: bundle) == host)
    }

    @Test func cancelDeletesThePairing() async throws {
        let service = service()
        _ = try await reveal(service)
        try await service.cancel()
        #expect(store.keys().isEmpty)
        #expect(try await service.pending() == nil)
        await #expect(throws: PairingError.noPending) {
            try await service.complete(bundle: "AAAA")
        }
    }

    @Test func aBadChallengeIsRefusedAndThePairingGoesOn() async throws {
        let service = service()
        let commitment = try await service.start(scope: "scope-a", node: "app-1")
        await #expect(throws: PairingError.badChallenge) {
            try await service.reveal(challenge: "not a challenge")
        }
        #expect(try await service.pending() == .commitment(scope: "scope-a", text: commitment))
    }

    @Test func theAddressIsTheFirstHubsHostAndPort() {
        let paired = PairedScope(
            scope: "s", rootPublicKey: Data(), nodeID: "n", mailbox: "m", natsUser: "u",
            hubs: [PairedHub(nodeID: "h", appWebSocketURLs: ["wss://hub.example.net/app", "wss://other.invalid"])])
        #expect(MeshPairingService.item(paired).address == "hub.example.net")
    }
}
