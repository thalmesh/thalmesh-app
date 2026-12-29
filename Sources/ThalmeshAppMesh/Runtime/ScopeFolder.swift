import CryptoKit
import Foundation

/// The folder one paired scope keeps its files in: the hub CA, the inbox and outbox databases and the link's
/// saved state. It is named by the SHA-256 of the scope id, so no scope id shows in a path. The folder is kept
/// out of backups, and its files are readable once the device was unlocked after boot.
public struct ScopeFolder: Sendable {
    /// The folder itself.
    public let url: URL

    /// The folder of `scope` inside `base`.
    public init(base: URL, scope: String) {
        url = base.appendingPathComponent(Self.name(of: scope), isDirectory: true)
    }

    /// The default base: "ThalmeshApp/Scopes" in Application Support.
    public static func defaultBase() throws -> URL {
        try FileManager.default
            .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("ThalmeshApp", isDirectory: true)
            .appendingPathComponent("Scopes", isDirectory: true)
    }

    /// The folder name of a scope: the lowercase hex SHA-256 of its id.
    static func name(of scope: String) -> String {
        SHA256.hash(data: Data(scope.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Creates the folder if needed and keeps it out of backups.
    func prepare() throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        var folder = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        #if os(iOS)
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: url.path)
        #endif
    }

    /// Deletes the folder and everything in it; does nothing when it does not exist.
    func delete() throws {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return
        }
        try FileManager.default.removeItem(at: url)
    }

    /// Deletes the scope folders in `base` that belong to none of `scopes`. Only folders named like a scope folder
    /// (64 lowercase hex digits) are touched, and only directly inside `base`.
    static func sweep(base: URL, keeping scopes: Set<String>) throws {
        let kept = Set(scopes.map(name(of:)))
        guard let entries = try? FileManager.default.contentsOfDirectory(atPath: base.path) else {
            return
        }
        for entry in entries where isScopeFolderName(entry) && !kept.contains(entry) {
            try FileManager.default.removeItem(at: base.appendingPathComponent(entry, isDirectory: true))
        }
    }

    private static func isScopeFolderName(_ name: String) -> Bool {
        name.count == 64 && name.allSatisfy { ("0"..."9").contains($0) || ("a"..."f").contains($0) }
    }

    /// The file `name` in the folder.
    func file(_ name: String) -> URL {
        url.appendingPathComponent(name)
    }

    /// Writes `data` to the file `name`, atomically and readable only after the first unlock; returns its URL.
    @discardableResult
    func write(_ data: Data, to name: String) throws -> URL {
        try prepare()
        let target = file(name)
        try data.write(to: target, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return target
    }
}
