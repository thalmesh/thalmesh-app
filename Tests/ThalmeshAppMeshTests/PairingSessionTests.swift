import Foundation
import NKeys
import Testing
import ThalmeshIdentity
import ThalmeshMessaging
@testable import ThalmeshAppMesh

@Suite struct PairingSessionTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let store = InMemorySecretStore()
    private let approver: TestApprover

    init() throws {
        approver = try TestApprover()
    }

    private func begin(_ store: InMemorySecretStore? = nil, node: String = "app-1") throws -> PairingSession {
        let store = store ?? self.store
        let identity = DeviceIdentity(store: store, useSecureEnclave: false)
        return try PairingSession.start(scope: "scope-a", nodeID: node, store: store, identity: identity, now: start)
    }

    @Test func happyPathGivesThePairedScopeWithItsHub() throws {
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try approval.challengeText, now: start)
        let (sas, bundle) = try approver.finish(approval, requestText: shown.request)
        #expect(shown.sas == sas)
        #expect(shown.sas.count == 6)

        let paired = try session.complete(bundleText: bundle, now: start.addingTimeInterval(60))
        #expect(paired.scope == "scope-a")
        #expect(paired.nodeID == "app-1")
        #expect(paired.rootPublicKey == approver.root.publicKey.sec1)
        #expect(paired.hubs == [PairedHub(nodeID: "hub-a", appWebSocketURLs: [TestApprover.hubURL])])
        #expect(try PairedScopeStore(store: store).list() == [paired])
        #expect(try PairingSession(resuming: "scope-a", store: store) == nil)
    }

    @Test func theStoredKeysAreTheEnrolledOnes() throws {
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try approval.challengeText, now: start)
        let request = try TMJoinRequest(serializedBytes: try #require(Base64URL.decode(shown.request)))
        let paired = try session.complete(bundleText: try approver.finish(approval, requestText: shown.request).bundle, now: start)

        let signer = try #require(try DeviceIdentity(store: store, useSecureEnclave: false).signer(scope: "scope-a"))
        #expect(signer.publicKey.sec1 == request.identityPublicKey)
        let seed = try #require(try store.data(for: SecretKeys.natsSeed("scope-a")))
        #expect(try KeyPair(seed: String(decoding: seed, as: UTF8.self)).publicKeyEncoded == paired.natsUser)
    }

    @Test func aBundleForAnotherDeviceIsRefused() throws {
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        _ = try session.reveal(challengeText: try approval.challengeText, now: start)

        // The approver signs a bundle for a different device's request.
        let other = try begin(InMemorySecretStore(), node: "app-2")
        let shown = try other.reveal(challengeText: try approval.challengeText, now: start)
        let otherApproval = Approval(commitment: try #require(Base64URL.decode(other.commitmentText)), challenge: approval.challenge)
        let (_, bundle) = try approver.finish(otherApproval, requestText: shown.request)

        #expect(throws: PairingError.bundleRefused) {
            try session.complete(bundleText: bundle, now: start)
        }
        #expect(try PairedScopeStore(store: store).list().isEmpty)
    }

    @Test func aBundleWithoutAWssHubIsRefused() throws {
        let leafOnly = try TestApprover(appURLs: ["ws://hub-a.invalid:80"])
        #expect(throws: PairingError.noReachableHub) {
            try leafOnly.pair(try begin(), now: start)
        }
        #expect(try PairedScopeStore(store: store).list().isEmpty)
    }

    @Test func onlyWssURLsAreKept() throws {
        let mixed = try TestApprover(appURLs: ["ws://hub-a.invalid:80", TestApprover.hubURL])
        let paired = try mixed.pair(try begin(), now: start)
        #expect(paired.hubs.map(\.appWebSocketURLs) == [[TestApprover.hubURL]])
    }

    @Test func aSecondChallengeIsRefusedAlsoAfterARestart() throws {
        let session = try begin()
        let first = try approver.begin(commitmentText: session.commitmentText)
        let second = try approver.begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try first.challengeText, now: start)
        #expect(throws: PairingError.secondChallenge) {
            try session.reveal(challengeText: try second.challengeText, now: start)
        }

        let resumed = try #require(try PairingSession(resuming: "scope-a", store: store))
        #expect(throws: PairingError.secondChallenge) {
            try resumed.reveal(challengeText: try second.challengeText, now: start)
        }
        #expect(try resumed.reveal(challengeText: try first.challengeText, now: start) == shown)
    }

    @Test func aSecondChallengeIsRefusedThroughAnOlderSessionValue() throws {
        let older = try begin()
        let newer = try #require(try PairingSession(resuming: "scope-a", store: store))
        let first = try approver.begin(commitmentText: older.commitmentText)
        let second = try approver.begin(commitmentText: older.commitmentText)
        _ = try newer.reveal(challengeText: try first.challengeText, now: start)
        #expect(throws: PairingError.secondChallenge) {
            try older.reveal(challengeText: try second.challengeText, now: start)
        }
    }

    @Test func badTextGivesAPairingError() throws {
        let session = try begin()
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
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let text = try approval.challengeText
        let wrapped = " " + text.prefix(10) + "\n" + text.dropFirst(10) + "\n"
        #expect(try session.reveal(challengeText: wrapped, now: start).sas.count == 6)
    }

    @Test func aPairedScopeCannotBeStartedAgain() throws {
        _ = try approver.pair(try begin(), now: start)
        #expect(throws: PairingError.alreadyPaired("scope-a")) {
            try begin()
        }
    }
}
