import Foundation
import Testing
@testable import ThalmeshAppCore

/// The stores of the assistant's pictures, in memory and on disk.
@Suite struct AssistantPictureStoreTests {
    private let directory = FileManager.default.temporaryDirectory
        .appending(path: "assistant-pictures-\(UUID().uuidString)", directoryHint: .isDirectory)
    private let png = try! AssistantPicture(AssistantPictureTests.png)
    private let jpeg = try! AssistantPicture(AssistantPictureTests.jpeg)

    private func stores() -> [any AssistantPictureStore] {
        [MemoryAssistantPictureStore(), FileAssistantPictureStore(directory: directory)]
    }

    @Test func setGetAndRemove() throws {
        for store in stores() {
            #expect(store.picture(forScope: "scope-a") == nil)
            try store.set(png, forScope: "scope-a")
            try store.set(jpeg, forScope: "scope-a")
            #expect(store.picture(forScope: "scope-a") == jpeg, "the second picture replaces the first")
            try store.remove(scope: "scope-a")
            try store.remove(scope: "scope-a")
            #expect(store.picture(forScope: "scope-a") == nil)
        }
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func currentIsTheFirstScopeInOrderWithAPicture() throws {
        for store in stores() {
            try store.set(png, forScope: "scope-b")
            try store.set(jpeg, forScope: "scope-c")
            #expect(store.current(scopes: ["scope-a", "scope-b", "scope-c"]) == png)
            #expect(store.current(scopes: ["scope-c", "scope-b"]) == jpeg)
            #expect(store.current(scopes: ["scope-a"]) == nil)
            #expect(store.current(scopes: []) == nil)
            try store.remove(scope: "scope-b")
            #expect(store.current(scopes: ["scope-a", "scope-b", "scope-c"]) == jpeg)
            try store.remove(scope: "scope-c")
        }
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func picturesOutliveTheStoreValue() throws {
        try FileAssistantPictureStore(directory: directory).set(png, forScope: "scope-a")
        #expect(FileAssistantPictureStore(directory: directory).picture(forScope: "scope-a") == png)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func fileNamesNeverHoldTheScopeID() throws {
        let store = FileAssistantPictureStore(directory: directory)
        let scopes = ["scope-a", "../escape", "a/b", "Scope With Spaces"]
        for scope in scopes {
            try store.set(png, forScope: scope)
        }
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false))
        #expect(names.count == scopes.count)
        for name in names {
            #expect(name.count == 64 && name.allSatisfy(\.isHexDigit))
            #expect(!scopes.contains { name.contains($0) || name.contains("scope") })
        }
        #expect(store.picture(forScope: "../escape") == png)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func aFileThatIsNoLongerAPictureCountsAsNone() throws {
        let store = FileAssistantPictureStore(directory: directory)
        try store.set(png, forScope: "scope-a")
        try Data("garbage".utf8).write(to: store.file("scope-a"))
        #expect(store.picture(forScope: "scope-a") == nil)
        try? FileManager.default.removeItem(at: directory)
    }
}
