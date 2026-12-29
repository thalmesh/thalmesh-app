import CryptoKit
import Foundation

/// An `AssistantPictureStore` on disk: one file per scope in `directory`, named by the SHA-256 of the scope id so
/// no id ever reaches a path. Files are written atomically; on the iPhone they stay readable from the first
/// unlock after a restart, like the app's Keychain items.
public struct FileAssistantPictureStore: AssistantPictureStore {
    private let directory: URL

    /// `directory` is made on the first `set`; the app passes a folder under Application Support.
    public init(directory: URL) {
        self.directory = directory
    }

    public func set(_ picture: AssistantPicture, forScope scope: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        #if os(iOS)
        let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        #else
        let options: Data.WritingOptions = [.atomic]
        #endif
        try picture.data.write(to: file(scope), options: options)
    }

    public func remove(scope: String) throws {
        do {
            try FileManager.default.removeItem(at: file(scope))
        } catch CocoaError.fileNoSuchFile {
            return
        }
    }

    /// Nil also when the file cannot be read or no longer holds a valid picture.
    public func picture(forScope scope: String) -> AssistantPicture? {
        guard let data = try? Data(contentsOf: file(scope)) else {
            return nil
        }
        return try? AssistantPicture(data)
    }

    /// The file of a scope's picture.
    func file(_ scope: String) -> URL {
        let digest = SHA256.hash(data: Data(scope.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return directory.appending(path: name, directoryHint: .notDirectory)
    }
}
