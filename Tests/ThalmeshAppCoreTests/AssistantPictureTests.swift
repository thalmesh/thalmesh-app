import Foundation
import Testing
@testable import ThalmeshAppCore

/// What counts as a picture of the assistant.
@Suite struct AssistantPictureTests {
    static let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 13])
    static let jpeg = Data([0xFF, 0xD8, 0xFF, 0xE0, 0, 16])

    @Test func aPNGIsAccepted() throws {
        #expect(try AssistantPicture(Self.png).data == Self.png)
    }

    @Test func aJPEGIsAccepted() throws {
        #expect(try AssistantPicture(Self.jpeg).data == Self.jpeg)
    }

    @Test func aPictureOfExactlyTheLimitIsAccepted() throws {
        let data = Self.png + Data(count: AssistantPicture.maxBytes - Self.png.count)
        #expect(try AssistantPicture(data).data.count == AssistantPicture.maxBytes)
    }

    @Test(arguments: [
        Data("GIF89a".utf8) + Data(count: 10),
        Data("not a picture".utf8),
        Data([0x89, 0x50, 0x4E]),
        Data(),
    ])
    func otherBytesAreRefused(_ data: Data) {
        #expect(throws: AssistantPictureError.notPNGOrJPEG) {
            try AssistantPicture(data)
        }
    }

    @Test func aPictureOverTheLimitIsRefused() {
        let data = Self.png + Data(count: AssistantPicture.maxBytes)
        #expect(throws: AssistantPictureError.tooLarge) {
            try AssistantPicture(data)
        }
    }
}
