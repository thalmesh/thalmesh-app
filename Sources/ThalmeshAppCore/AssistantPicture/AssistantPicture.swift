import Foundation

/// A picture of the assistant that a paired host offered: PNG or JPEG bytes of at most `maxBytes`. Only the first
/// bytes are checked here; the app decodes the picture and drops one it cannot show.
public struct AssistantPicture: Hashable, Sendable {
    /// The largest picture accepted, in bytes.
    public static let maxBytes = 256 * 1024

    private static let pngMagic: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
    private static let jpegMagic: [UInt8] = [0xFF, 0xD8, 0xFF]

    /// The bytes as the host sent them.
    public let data: Data

    /// Accepts `data` when it starts like a PNG or a JPEG and is no larger than `maxBytes`.
    public init(_ data: Data) throws(AssistantPictureError) {
        guard data.count <= Self.maxBytes else {
            throw .tooLarge
        }
        guard data.starts(with: Self.pngMagic) || data.starts(with: Self.jpegMagic) else {
            throw .notPNGOrJPEG
        }
        self.data = data
    }
}
