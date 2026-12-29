import SwiftUI

/// One answer row of the question card: an indicator (radio for one choice, checkbox for several), the label
/// and an optional explanation. Selected shows as a heavier border and a filled indicator, and as the
/// selected trait for VoiceOver.
struct QuestionOptionRow: View {
    let label: String
    var detail = ""
    let selected: Bool
    let multiple: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .imageScale(.large)
                    .foregroundStyle(selected ? Theme.accent : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .foregroundStyle(.primary)
                    if !detail.isEmpty {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: Theme.target, alignment: .leading)
            .background(Theme.panelQuiet.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(selected ? Theme.accent : Theme.outline, lineWidth: selected ? 2 : 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(detail.isEmpty ? label : label + ". " + detail)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var symbol: String {
        if multiple {
            return selected ? "checkmark.square.fill" : "square"
        }
        return selected ? "largecircle.fill.circle" : "circle"
    }
}
