import SwiftUI
import ThalmeshAppCore

/// Pairing with a host by pasting codes, one screen per step. Carries on with a pairing in progress when it
/// opens. Cancel asks first once a pairing has begun. `onClose` gets the paired host, or nil when cancelled.
public struct PairingFlowView: View {
    @State private var flow: PairingFlow
    @State private var confirmsCancel = false
    private let onClose: (PairedHostItem?) -> Void

    public init(service: any PairingService, onClose: @escaping (PairedHostItem?) -> Void) {
        _flow = State(initialValue: PairingFlow(service: service))
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                content
                    .padding(20)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("Pair with a host")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { cancelButton }
            .confirmationDialog("Cancel pairing?", isPresented: $confirmsCancel, titleVisibility: .visible) {
                Button("Cancel pairing", role: .destructive) {
                    Task { await cancelAndClose() }
                }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("The keys made for this pairing are deleted. The host never learns about this device.")
            }
        }
        .interactiveDismissDisabled()
        .task { await flow.resume() }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 520)
        #endif
    }

    @ViewBuilder private var content: some View {
        switch flow.step {
        case .names:
            PairingNamesStep(flow: flow)
        case .commitment(_, let text):
            PairingCommitmentStep(flow: flow, commitment: text)
        case .code(_, let request, let code):
            PairingCodeStep(flow: flow, request: request, code: code) {
                Task { await cancelAndClose() }
            }
        case .done(let host):
            PairingDoneStep(host: host) { onClose(host) }
        }
    }

    @ToolbarContentBuilder private var cancelButton: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            if case .done = flow.step {
                EmptyView()
            } else {
                Button("Cancel") {
                    if flow.step == .names {
                        onClose(nil)
                    } else {
                        confirmsCancel = true
                    }
                }
                .disabled(flow.isWorking)
                .accessibilityIdentifier("pairing-cancel")
            }
        }
    }

    /// Cancels the pairing and closes, unless cancelling failed: then the flow shows why and stays open.
    private func cancelAndClose() async {
        guard !flow.isWorking else {
            return
        }
        await flow.cancel()
        if flow.error == nil {
            onClose(nil)
        }
    }
}
