import Foundation
import Testing
import ThalmeshIdentity
@testable import ThalmeshAppMesh

@Suite struct PairingSessionTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let store = InMemorySecretStore()
    private let approver: TestApprover

    init() throws {
        approver = try TestApprover()
    }

    private func begin() throws -> PairingSession {
        let identity = DeviceIdentity(store: store, useSecureEnclave: false)
        return try PairingSession.start(scope: "scope-a", nodeID: "app-1", store: store, identity: identity, now: start)
    }

    @Test func happyPathGivesThePairedScopeWithItsHub() throws {
        var session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try approval.challengeText, now: start)
        let (sas, bundle) = try approver.finish(approval, requestText: shown.request, caHint: "/etc/ca.pem")
        #expect(shown.sas == sas)
        #expect(shown.sas.count == 6)

        let paired = try session.complete(bundleText: bundle, now: start.addingTimeInterval(60))
        #expect(paired.scope == "scope-a")
        #expect(paired.nodeID == "app-1")
        #expect(paired.rootPublicKey == approver.root.publicKey.sec1)
        #expect(paired.hubs == [PairedHub(nodeID: "hub-a", appWebSocketURLs: [TestApprover.hubURL])])
        #expect(paired.caPathHint == "/etc/ca.pem")
        #expect(RosterFields.isNATSUser(paired.natsUser))
        #expect(try PairedScopeStore(store: store).list() == [paired])
        #expect(try PairingSession(resuming: "scope-a", store: store) == nil)
    }

    @Test func aBundleForAnotherDeviceIsRefused() throws {
        var session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        _ = try session.reveal(challengeText: try approval.challengeText, now: start)

        // The approver signs a bundle for a different device's request.
        let otherStore = InMemorySecretStore()
        var other = try PairingSession.start(
            scope: "scope-a", nodeID: "app-2", store: otherStore,
            identity: DeviceIdentity(store: otherStore, useSecureEnclave: false), now: start)
        let shown = try other.reveal(challengeText: try approval.challengeText, now: start)
        let otherApproval = Approval(commitment: try #require(Base64URL.decode(other.commitmentText)), challenge: approval.challenge)
        let (_, bundle) = try approver.finish(otherApproval, requestText: shown.request)

        #expect(throws: PairingError.bundleRefused) {
            try session.complete(bundleText: bundle, now: start)
        }
        #expect(try PairedScopeStore(store: store).list().isEmpty)
    }

    @Test func aSecondChallengeIsRefusedAlsoAfterARestart() throws {
        var session = try begin()
        let first = try approver.begin(commitmentText: session.commitmentText)
        let second = try approver.begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try first.challengeText, now: start)
        #expect(throws: PairingError.secondChallenge) {
            try session.reveal(challengeText: try second.challengeText, now: start)
        }

        var resumed = try #require(try PairingSession(resuming: "scope-a", store: store))
        #expect(throws: PairingError.secondChallenge) {
            try resumed.reveal(challengeText: try second.challengeText, now: start)
        }
        #expect(try resumed.reveal(challengeText: try first.challengeText, now: start) == shown)
    }

    @Test func aPairingExpiresAfterFifteenMinutes() throws {
        var session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let late = start.addingTimeInterval(15 * 60 + 1)
        #expect(throws: PairingError.expired) {
            try session.reveal(challengeText: try approval.challengeText, now: late)
        }
        #expect(store.keys.isEmpty)
    }

    @Test func badTextGivesAPairingError() throws {
        var session = try begin()
        #expect(throws: PairingError.badChallenge) {
            try session.reveal(challengeText: "not base64 !", now: start)
        }
        #expect(throws: PairingError.notRevealed) {
            try session.complete(bundleText: "AAAA", now: start)
        }
        let approval = try approver.begin(commitmentText: session.commitmentText)
        _ = try session.reveal(challengeText: try approval.challengeText, now: start)
        #expect(throws: PairingError.badBundle) {
            try session.complete(bundleText: "%%%", now: start)
        }
    }

    @Test func pastedTextMayHaveWhitespace() throws {
        var session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let text = try approval.challengeText
        let wrapped = " " + text.prefix(10) + "\n" + text.dropFirst(10) + "\n"
        #expect(try session.reveal(challengeText: wrapped, now: start).sas.count == 6)
    }

    @Test func aPairedScopeCannotBeStartedAgain() throws {
        var session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try approval.challengeText, now: start)
        _ = try session.complete(bundleText: try approver.finish(approval, requestText: shown.request).bundle, now: start)
        #expect(throws: PairingError.alreadyPaired("scope-a")) {
            try begin()
        }
    }
}
