import Foundation
import Testing
@testable import ThalmeshAppMesh

@Suite struct ScopeFolderSweepTests {
    private let base = FileManager.default.temporaryDirectory.appendingPathComponent("sweep-" + UUID().uuidString)

    private func make(_ name: String) throws {
        try FileManager.default.createDirectory(
            at: base.appendingPathComponent(name), withIntermediateDirectories: true)
    }

    private func exists(_ name: String) -> Bool {
        FileManager.default.fileExists(atPath: base.appendingPathComponent(name).path)
    }

    @Test func removesOnlyScopeFoldersOfScopesThatAreNotKept() throws {
        defer { try? FileManager.default.removeItem(at: base) }
        let kept = ScopeFolder.name(of: "a")
        let old = ScopeFolder.name(of: "gone")
        try make(kept)
        try make(old)
        try make("notes")
        try ScopeFolder.sweep(base: base, keeping: ["a"])
        #expect(exists(kept))
        #expect(!exists(old))
        #expect(exists("notes"))
    }

    @Test func aMissingBaseIsFine() throws {
        try ScopeFolder.sweep(base: base, keeping: [])
    }

    @Test func theProblemTextIsTwoSentences() {
        struct Plain: LocalizedError { var errorDescription: String? { "The thing broke." } }
        #expect(MeshLinkProblem.text(for: Plain()) == "Cannot connect: The thing broke. Remove the host and pair again if this stays.")
    }
}
