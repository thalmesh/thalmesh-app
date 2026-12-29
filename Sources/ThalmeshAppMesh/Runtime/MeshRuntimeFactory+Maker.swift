extension MeshRuntimeFactory: ScopeMeshMaker {
    public func makeMesh(for scope: PairedScope) async throws -> any ScopeMesh {
        let (link, runtime) = try await makeLink(for: scope)
        return LiveScopeMesh(host: link, runtime: runtime)
    }

    public func deleteFiles(of scope: String) throws {
        try ScopeFolder(base: base, scope: scope).delete()
    }

    public func deleteFiles(keeping scopes: Set<String>) throws {
        try ScopeFolder.sweep(base: base, keeping: scopes)
    }
}
