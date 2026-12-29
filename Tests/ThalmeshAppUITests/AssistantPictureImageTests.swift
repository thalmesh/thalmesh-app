import CoreGraphics
import Foundation
import ImageIO
import Testing
import ThalmeshAppCore
@testable import ThalmeshAppUI

/// Decoding a picture of the assistant: real images within the limit decode, larger or broken ones give none.
@Suite struct AssistantPictureImageTests {
    @Test func aSmallPNGDecodes() throws {
        let picture = try AssistantPicture(Self.png(width: 64, height: 64))
        #expect(AssistantPictureImage.image(picture) != nil)
    }

    @Test func thePixelLimitIsInclusive() throws {
        let limit = AssistantPictureImage.maxPixels
        let picture = try AssistantPicture(Self.png(width: limit, height: 1))
        #expect(AssistantPictureImage.image(picture) != nil)
    }

    @Test func aWiderOrTallerPictureGivesNone() throws {
        let over = AssistantPictureImage.maxPixels + 1
        let wide = try AssistantPicture(Self.png(width: over, height: 1))
        let tall = try AssistantPicture(Self.png(width: 1, height: over))
        #expect(AssistantPictureImage.image(wide) == nil)
        #expect(AssistantPictureImage.image(tall) == nil)
    }

    @Test func aPictureThatOnlyStartsLikeAPNGGivesNone() throws {
        var data = try Self.png(width: 8, height: 8).prefix(8)
        data.append(Data(repeating: 0x42, count: 64))
        let picture = try AssistantPicture(Data(data))
        #expect(AssistantPictureImage.image(picture) == nil)
    }

    /// An opaque grey PNG of the given size, encoded with ImageIO.
    static func png(width: Int, height: Int) throws -> Data {
        let context = try #require(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue))
        context.setFillColor(gray: 0.5, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let output = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(output as CFMutableData, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }
}
