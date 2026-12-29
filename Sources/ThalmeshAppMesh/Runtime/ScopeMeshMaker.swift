/// Where `MeshLinks` gets the mesh of a scope, and how it deletes the scope's files. `MeshRuntimeFactory` is the
/// real one; tests use fakes.
public protocol ScopeMeshMaker: Sendable {
    /// A mesh for `scope`, not started. Throws why the scope cannot connect (see `MeshRuntimeError`).
    func makeMesh(for scope: PairedScope) async throws -> any ScopeMesh

    /// Deletes everything the scope keeps on disk. Call it after the mesh was stopped.
    func deleteFiles(of scope: String) throws

    /// Deletes the files of every scope not in `scopes`, which a failed `deleteFiles(of:)` may have left behind.
    func deleteFiles(keeping scopes: Set<String>) throws
}
