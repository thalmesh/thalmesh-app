import Foundation

/// Where a scope's link state is saved: one JSON file in the scope's folder, kept out of backups and readable
/// only after the first unlock. A file that does not decode, or is of another version, is copied aside before an
/// empty state is given, so the next save does not destroy it.
public struct MeshLinkStateFile: Sendable {
    static let name = "link-state.json"
    /// A copy kept aside is named by this and a random id, so a second one never overwrites the first.
    static let asidePrefix = "link-state.json.unreadable-"

    private let folder: ScopeFolder

    public init(folder: ScopeFolder) {
        self.folder = folder
    }

    /// The saved state, or an empty one when there is none or the file cannot be used. Throws when the file is
    /// there and cannot be read, or cannot be copied aside: a save would then overwrite it.
    public func load() throws -> MeshLinkState {
        let data: Data
        do {
            data = try Data(contentsOf: folder.file(Self.name))
        } catch CocoaError.fileReadNoSuchFile {
            return MeshLinkState()
        }
        guard let state = try? JSONDecoder().decode(MeshLinkState.self, from: data),
              state.version == MeshLinkState.currentVersion
        else {
            try folder.write(data, to: Self.asidePrefix + UUID().uuidString.lowercased())
            ScopeRuntime.log.error("link state not usable, kept aside")
            return MeshLinkState()
        }
        return state
    }

    /// Replaces the saved state with `state`.
    public func save(_ state: MeshLinkState) throws {
        try folder.write(try JSONEncoder().encode(state), to: Self.name)
    }
}
