import Foundation
import NKeys
import Testing
import ThalmeshIdentity
@testable import ThalmeshAppMesh

@Suite struct SecretsTests {
    private let store = InMemorySecretStore()

    @Test func theStoreRoundTrips() throws {
        try store.set(Data([1, 2]), for: "a")
        try store.set(Data([3]), for: "a")
        #expect(try store.data(for: "a") == Data([3]))
        try store.delete("a")
        try store.delete("a")
        #expect(try store.data(for: "a") == nil)
    }

    @Test func aSoftwareKeyLoadsAndSigns() throws {
        let identity = DeviceIdentity(store: store, useSecureEnclave: false)
        #expect(!identity.isHardwareBacked)
        #expect(try identity.signer(scope: "scope-a") == nil)
        let made = try identity.makeSigner(scope: "scope-a")
        let loaded = try #require(try identity.signer(scope: "scope-a"))
        #expect(loaded.publicKey == made.publicKey)
        let sig = try loaded.sign(context: "test", message: Data("hello".utf8))
        #expect(made.publicKey.verify(context: "test", message: Data("hello".utf8), signature: sig))
    }

    @Test func aCorruptStoredKeyIsUnreadable() throws {
        try store.set(Data([2, 1, 2, 3]), for: SecretKeys.identity("scope-a"))
        #expect(throws: PairingError.storedKeyUnreadable) {
            try DeviceIdentity(store: store, useSecureEnclave: false).signer(scope: "scope-a")
        }
    }

    @Test func theNatsSeedStaysInTheStore() throws {
        let user = try NatsUserKey.make(scope: "scope-a", store: store)
        #expect(RosterFields.isNATSUser(user))
        let credential = try #require(try NatsUserKey.credential(scope: "scope-a", store: store))
        guard case .nkeySeed(let seed) = credential else {
            Issue.record("expected a seed credential")
            return
        }
        #expect(try KeyPair(seed: seed).publicKeyEncoded == user)
        #expect(!credential.description.contains(seed))
    }

    @Test func removingAScopeDeletesItsSecrets() throws {
        let identity = DeviceIdentity(store: store, useSecureEnclave: false)
        let approver = try TestApprover()
        let session = try PairingSession.start(scope: "scope-a", nodeID: "app-1", store: store, identity: identity)
        _ = try approver.pair(session, now: .now)
        #expect(store.keys().contains(SecretKeys.identity("scope-a")))
        #expect(store.keys().contains(SecretKeys.natsSeed("scope-a")))

        let paired = PairedScopeStore(store: store)
        try paired.remove("scope-a")
        #expect(try paired.list().isEmpty)
        #expect(store.keys() == [SecretKeys.pairedScopes])
    }
}
