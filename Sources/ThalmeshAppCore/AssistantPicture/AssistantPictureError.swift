import Foundation

/// Why a picture of the assistant was refused.
public enum AssistantPictureError: LocalizedError, Equatable {
    /// More bytes than `AssistantPicture.maxBytes`.
    case tooLarge
    /// Neither a PNG nor a JPEG.
    case notPNGOrJPEG

    public var errorDescription: String? {
        switch self {
        case .tooLarge:
            return "The picture of the assistant is larger than 256 KiB."
        case .notPNGOrJPEG:
            return "The picture of the assistant is not a PNG or a JPEG."
        }
    }
}
