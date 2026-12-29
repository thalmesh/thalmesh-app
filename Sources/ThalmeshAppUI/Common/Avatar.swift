import SwiftUI
import ThalmeshAppCore

/// A round avatar with the chat's initial. The assistant gets a teal gradient disc; the others a colour taken
/// from their id. The initial repeats the title, so the disc is hidden from VoiceOver.
struct Avatar: View {
    let title: String
    let chat: ChatID
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 44

    var body: some View {
        Text(title.prefix(1).uppercased())
            .font(.headline)
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(disc, in: Circle())
            .accessibilityHidden(true)
    }

    private var disc: AnyShapeStyle {
        if chat.isAssistant {
            return AnyShapeStyle(LinearGradient(
                colors: [Color(light: 0x0B6B73, dark: 0x1F8F99), Color(light: 0x0A4A52, dark: 0x0F5F68)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing))
        }
        return AnyShapeStyle(Color(hue: AvatarTint.hue(for: chat), saturation: 0.55, brightness: 0.5))
    }
}
