import Foundation

/// Where a scope's link state is saved: one JSON file in the scope's folder, kept out of backups and readable
/// only after the first unlock. Loading never fails: a missing or unreadable file, or one of another version,
/// gives an empty state.
public struct MeshLinkStateFile: Sendable {
    static let name = "link-state.json"

    private let folder: ScopeFolder

    public init(folder: ScopeFolder) {
        self.folder = folder
    }

    /// The saved state, or an empty one.
    public func load() -> MeshLinkState {
        guard let data = try? Data(contentsOf: folder.file(Self.name)),
              let state = try? JSONDecoder().decode(MeshLinkState.self, from: data),
              state.version == MeshLinkState.currentVersion
        else {
            return MeshLinkState()
        }
        return state
    }

    /// Replaces the saved state with `state`.
    public func save(_ state: MeshLinkState) throws {
        try folder.write(try JSONEncoder().encode(state), to: Self.name)
    }
}
