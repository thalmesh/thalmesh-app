import ImageIO
import SwiftUI
import ThalmeshAppCore

/// Decodes a picture of the assistant for the avatar. A picture that does not decode, or is wider or taller than
/// `maxPixels`, gives none.
public enum AssistantPictureImage {
    /// The largest width and height accepted, in pixels.
    public static let maxPixels = 1024

    public static func image(_ picture: AssistantPicture) -> Image? {
        guard let source = CGImageSourceCreateWithData(picture.data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0, width <= maxPixels, height <= maxPixels
        else {
            return nil
        }
        // Decoded now, so a broken picture is found here and not when the avatar is drawn.
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        guard let decoded = CGImageSourceCreateImageAtIndex(source, 0, options) else {
            return nil
        }
        return Image(decorative: decoded, scale: 1)
    }
}
