import Foundation
import Testing
import ThalmeshIdentity
@testable import ThalmeshAppMesh

/// Cancel, expiry, restarts and the sweep: none may ever touch the keys of a paired scope.
@Suite struct PairingLifecycleTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let late = Date(timeIntervalSince1970: 1_800_000_000 + 15 * 60 + 1)
    private let store = InMemorySecretStore()
    private let approver: TestApprover

    init() throws {
        approver = try TestApprover()
    }

    private func begin(now: Date? = nil) throws -> PairingSession {
        let identity = DeviceIdentity(store: store, useSecureEnclave: false)
        return try PairingSession.start(scope: "scope-a", nodeID: "app-1", store: store, identity: identity, now: now ?? start)
    }

    private var pairedKeys: [String] {
        [SecretKeys.pairedScopes, SecretKeys.identity("scope-a"), SecretKeys.natsSeed("scope-a")].sorted()
    }

    @Test func cancelBeforeCompletionRemovesEverything() throws {
        let session = try begin()
        try session.cancel()
        #expect(store.keys().isEmpty)
        #expect(throws: PairingError.noPending) {
            try session.reveal(challengeText: "AAAA", now: start)
        }
    }

    @Test func cancelAfterCompletionKeepsThePairedSecrets() throws {
        let session = try begin()
        _ = try approver.pair(session, now: start)
        try session.cancel()
        #expect(store.keys() == pairedKeys)
    }

    @Test func completingTwiceIsRefusedAndKeepsThePairedSecrets() throws {
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try approval.challengeText, now: start)
        let bundle = try approver.finish(approval, requestText: shown.request).bundle
        _ = try session.complete(bundleText: bundle, now: start)
        #expect(throws: PairingError.noPending) {
            try session.complete(bundleText: bundle, now: start)
        }
        #expect(store.keys() == pairedKeys)
    }

    @Test func lateStepsAfterASuccessfulPairingKeepThePairedSecrets() throws {
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        _ = try approver.pair(session, now: start)
        #expect(throws: PairingError.noPending) {
            try session.reveal(challengeText: try approval.challengeText, now: late)
        }
        try PairingSession.sweepExpired(store: store, now: late)
        #expect(store.keys() == pairedKeys)
    }

    @Test func revealExpiresAfterFifteenMinutes() throws {
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        #expect(throws: PairingError.expired) {
            try session.reveal(challengeText: try approval.challengeText, now: late)
        }
        #expect(store.keys().isEmpty)
    }

    @Test func completeExpiresAfterFifteenMinutes() throws {
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try approval.challengeText, now: start)
        let bundle = try approver.finish(approval, requestText: shown.request).bundle
        #expect(throws: PairingError.expired) {
            try session.complete(bundleText: bundle, now: late)
        }
        #expect(store.keys().isEmpty)
    }

    @Test func aClockSetBackExpires() throws {
        let session = try begin()
        let approval = try approver.begin(commitmentText: session.commitmentText)
        _ = try session.reveal(challengeText: try approval.challengeText, now: start.addingTimeInterval(-60))
        #expect(throws: PairingError.expired) {
            try session.reveal(challengeText: try approval.challengeText, now: start.addingTimeInterval(-121))
        }
    }

    @Test func aNewStartReplacesTheOldSessionAndItsKeys() throws {
        let old = try begin()
        let oldIdentity = try store.data(for: SecretKeys.identity("scope-a"))
        let new = try begin()
        #expect(try store.data(for: SecretKeys.identity("scope-a")) != oldIdentity)
        #expect(throws: PairingError.noPending) {
            try old.reveal(challengeText: "AAAA", now: start)
        }
        try old.cancel()
        #expect(try PairingSession(resuming: "scope-a", store: store)?.commitmentText == new.commitmentText)
    }

    @Test func theSweepRemovesOnlyExpiredPairings() throws {
        _ = try begin()
        try PairingSession.sweepExpired(store: store, now: start.addingTimeInterval(60))
        #expect(store.keys().count == 3)
        try PairingSession.sweepExpired(store: store, now: late)
        #expect(store.keys().isEmpty)
    }
}
