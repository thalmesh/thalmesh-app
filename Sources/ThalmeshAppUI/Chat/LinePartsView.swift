import SwiftUI
import ThalmeshAppCore

/// The parts of one line. A part with a label shows it small and bold above the text; a part with an accent or
/// attention tone gets a 3 pt bar on its leading side. A plain, unlabelled part is just text.
struct LinePartsView: View {
    let parts: [LinePart]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                partView(part)
            }
        }
    }

    @ViewBuilder private func partView(_ part: LinePart) -> some View {
        if part.label == nil && part.tone == .plain {
            Text(part.text)
        } else {
            HStack(alignment: .top, spacing: 8) {
                if part.tone != .plain {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(color(part.tone))
                        .frame(width: 3)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    if let label = part.label {
                        Text(label)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                    Text(part.text)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func color(_ tone: LinePartTone) -> Color {
        tone == .attention ? Theme.attention : Theme.accent
    }
}
