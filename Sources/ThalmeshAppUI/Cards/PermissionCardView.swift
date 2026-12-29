import SwiftUI
import ThalmeshAppCore

/// The card for a permission request: what, where and how long as a plain table, Deny always one tap, and one
/// Allow button per length the host offers (the longest is the primary one). Allow goes through the gate.
struct PermissionCardView: View {
    let request: PermissionRequest
    let model: AppModel
    let gate: ApprovalGate
    let maxHeight: CGFloat
    /// The host refused or did not answer: the sentence for the user. The bottom bar shows it.
    let onNotice: (String) -> Void

    @State private var working = false
    /// The length waiting for the user's yes to where an outside request reaches.
    @State private var confirmingOutside: PermissionLength?

    var body: some View {
        let choices = PermissionChoices.ordered(request.choices)
        CardFrame(
            title: request.title,
            subtitle: "Needs your approval",
            accessibilityName: "Permission request from " + request.asker,
            maxHeight: maxHeight
        ) {
            details
        } actions: {
            VStack(alignment: .leading, spacing: 8) {
                if let reason = request.unavailableReason {
                    Text(reason)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    buttons(choices)
                    Text(finePrint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .alert(
            "Allow outside its folders?",
            isPresented: Binding(
                get: { confirmingOutside != nil },
                set: { if !$0 { confirmingOutside = nil } }),
            presenting: confirmingOutside
        ) { length in
            Button("Allow") { confirmed(length) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Outside its folders: \(PermissionPlace(request.place).value)")
        }
    }

    private var details: some View {
        Grid(alignment: .topLeading, horizontalSpacing: 14, verticalSpacing: 8) {
            GridRow {
                label("What")
                Text(request.what)
                    .font(.callout.monospaced())
                    .textSelection(.enabled)
                    .gridColumnAlignment(.leading)
            }
            GridRow {
                label("Where")
                place
                    .gridColumnAlignment(.leading)
            }
            GridRow {
                label("How long")
                Text(PermissionChoices.shortestText(request.choices))
                    .font(.callout)
                    .gridColumnAlignment(.leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func label(_ name: String) -> some View {
        Text(name)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }

    /// The prefix in plain words, only the place itself in monospace.
    private var place: some View {
        let place = PermissionPlace(request.place)
        return VStack(alignment: .leading, spacing: 2) {
            if !place.prefix.isEmpty {
                Text(place.prefix)
                    .font(.callout)
            }
            Text(place.value)
                .font(.callout.monospaced())
                .textSelection(.enabled)
        }
    }

    private func buttons(_ choices: [PermissionLength]) -> some View {
        let primary = PermissionChoices.primary(choices)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { buttonViews(choices, primary) }
            VStack(spacing: 8) { buttonViews(choices, primary) }
        }
        .disabled(working)
    }

    @ViewBuilder private func buttonViews(_ choices: [PermissionLength], _ primary: PermissionLength?) -> some View {
        Button("Deny") { submit(nil) }
            .buttonStyle(CardButtonStyle(kind: .destructive))
        ForEach(choices, id: \.self) { length in
            Button(length.allowTitle) { allow(length) }
                .buttonStyle(CardButtonStyle(kind: length == primary ? .primary : .secondary))
        }
    }

    private var finePrint: String {
        var text = "Allowing asks you to confirm it is you."
        if request.outside {
            text += " This one reaches outside \(request.asker)’s folders, so you confirm where first."
        }
        return text
    }

    private func allow(_ length: PermissionLength) {
        guard !working else {
            return
        }
        if request.outside {
            confirmingOutside = length
        } else {
            confirmed(length)
        }
    }

    private func confirmed(_ length: PermissionLength) {
        guard !working else {
            return
        }
        working = true
        Task {
            switch await gate.confirm(reason: request.title) {
            case .confirmed:
                await decide(length)
            case .cancelled:
                break
            case .refused(let notice):
                onNotice(notice)
            }
            working = false
        }
    }

    private func submit(_ length: PermissionLength?) {
        guard !working else {
            return
        }
        working = true
        Task {
            await decide(length)
            working = false
        }
    }

    private func decide(_ length: PermissionLength?) async {
        let decision = PermissionDecision(request: request.id, chat: request.chat, allow: length)
        if let notice = await model.decide(decision) {
            onNotice(notice)
        }
    }
}
