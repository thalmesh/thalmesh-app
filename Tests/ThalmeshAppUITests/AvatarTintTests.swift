import Testing
import ThalmeshAppCore
@testable import ThalmeshAppUI

@Suite struct AvatarTintTests {
    @Test func sameChatSameHue() {
        let chat = ChatID(host: HostID("demo"), session: "juniper")
        #expect(AvatarTint.hue(for: chat) == AvatarTint.hue(for: ChatID(host: HostID("demo"), session: "juniper")))
    }

    @Test func hueStaysInRange() {
        for name in ["a", "juniper", "tern", "quill", "marlow", ""] {
            let hue = AvatarTint.hue(for: ChatID(host: HostID("demo"), session: name))
            #expect(hue >= 0 && hue < 1)
        }
    }

    @Test func fixedValueSoItNeverDriftsBetweenRuns() {
        // FNV-1a of "demo/tern" mod 360; a change here recolours every avatar on every device.
        #expect(AvatarTint.hue(for: ChatID(host: HostID("demo"), session: "tern")) == 216.0 / 360)
    }

    @Test func differentChatsUsuallyDiffer() {
        let hues = Set(["juniper", "tern", "quill", "marlow"].map {
            AvatarTint.hue(for: ChatID(host: HostID("demo"), session: $0))
        })
        #expect(hues.count > 1)
    }
}
