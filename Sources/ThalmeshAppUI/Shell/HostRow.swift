import SwiftUI

/// A host in the hosts lists: its name and a line with its address and its state in words. The dot, when there
/// is one, only repeats the words.
struct HostRow: View {
    let name: String
    let detail: String
    var dot: Color?

    var body: some View {
        HStack(spacing: 12) {
            if let dot {
                StatusDot(color: dot)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Theme.target, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
