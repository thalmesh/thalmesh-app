import Foundation
import Testing
import ThalmeshClient
@testable import ThalmeshAppMesh

/// The client configuration of a paired scope, its folder, and what the factory refuses.
@Suite struct MeshScopeConfigTests {
    func config(_ fixture: MeshRuntimeFixture) throws -> (ScopeConfig, ScopeFolder) {
        let folder = ScopeFolder(base: fixture.base, scope: "scope-a")
        let credential = try #require(try NatsUserKey.credential(scope: "scope-a", store: fixture.secrets))
        return (try MeshScopeConfig.make(for: fixture.scope, credential: credential, folder: folder), folder)
    }

    @Test func theConfigHasTheMailboxAndEveryHubsWebSocketURLsInOrder() throws {
        let fixture = try MeshRuntimeFixture()
        let (config, _) = try config(fixture)
        #expect(config.scope == "scope-a")
        #expect(config.mailbox == "mb-app")
        #expect(config.hubs.urls.map(\.absoluteString) == ["wss://hub-a.example.net/app", "wss://hub-b.example.net/app"])
        let one = MeshScopeConfig.only(MeshRuntimeFixture.hubB, of: config)
        #expect(one.hubs.urls.map(\.absoluteString) == ["wss://hub-b.example.net/app"])
    }

    @Test func theHubCAIsWrittenIntoAFolderNamedByTheScopesHash() throws {
        let fixture = try MeshRuntimeFixture()
        let (config, folder) = try config(fixture)
        let ca = try #require(config.rootCertificate)
        #expect(try Data(contentsOf: ca) == HubCAFixture.pem)
        #expect(ca.deletingLastPathComponent().standardizedFileURL == folder.url.standardizedFileURL)
        let name = folder.url.lastPathComponent
        #expect(name.count == 64)
        #expect(name.allSatisfy { $0.isHexDigit && !$0.isUppercase })
        #expect(!ca.path.contains("scope-a"))
        #expect(try folder.url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        #if os(iOS)
            let protection = try FileManager.default.attributesOfItem(atPath: ca.path)[.protectionKey] as? FileProtectionType
            #expect(protection == .completeUntilFirstUserAuthentication)
        #endif
    }

    @Test(arguments: [nil, Data()]) func aScopeWithoutHubCAIsRefused(pem: Data?) async throws {
        let fixture = try MeshRuntimeFixture(hubCA: pem)
        await #expect(throws: MeshRuntimeError.noHubCA) {
            _ = try await fixture.factory.makeLink(for: fixture.scope)
        }
        #expect(!FileManager.default.fileExists(atPath: fixture.base.path))
    }

    @Test func aScopeWithoutItsKeysIsRefused() throws {
        let fixture = try MeshRuntimeFixture()
        try fixture.secrets.delete(SecretKeys.identity("scope-a"))
        #expect(throws: MeshRuntimeError.noIdentityKey) {
            _ = try fixture.factory.makeRuntime(for: fixture.scope)
        }
        try fixture.secrets.delete(SecretKeys.natsSeed("scope-a"))
        #expect(throws: MeshRuntimeError.noCredential) {
            _ = try fixture.factory.makeRuntime(for: fixture.scope)
        }
    }

    @Test func aScopeWithoutAWebSocketHubIsRefused() throws {
        let fixture = try MeshRuntimeFixture()
        var scope = fixture.scope
        scope.hubs = [PairedHub(nodeID: "hub-a", appWebSocketURLs: ["https://hub-a.example.net/"])]
        #expect(throws: MeshRuntimeError.noHub) {
            _ = try fixture.factory.makeRuntime(for: scope)
        }
    }
}
