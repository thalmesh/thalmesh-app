import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Step 1: the scope to join (its id comes from whoever runs the host) and this device's name in it.
struct PairingNamesStep: View {
    let flow: PairingFlow
    @State private var scope = ""
    @State private var node = PairingFlow.nodeID(
        fromDeviceName: Self.deviceName,
        suffix: PairingFlow.randomSuffix())

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Ask whoever runs the host for the scope id. The device name is how the host lists this device.")
                .font(.callout)
                .foregroundStyle(.secondary)
            field("Scope", text: $scope, prompt: "home", name: "scope")
            field("This device", text: $node, prompt: "phone", name: "node")
            PairingErrorText(text: flow.error)
            Button("Continue") {
                Task { await flow.begin(scope: scope, node: node) }
            }
            .buttonStyle(CardButtonStyle(kind: .primary))
            .disabled(flow.isWorking || scope.isEmpty || node.isEmpty)
            .accessibilityIdentifier("names-continue")
        }
    }

    private func field(_ title: String, text: Binding<String>, prompt: String, name: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            TextField(title, text: text, prompt: Text(prompt))
                .font(.body.monospaced())
                .autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .padding(.horizontal, 12)
                .frame(minHeight: Theme.target)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.outline))
                .accessibilityIdentifier("\(name)-input")
        }
    }

    /// The name the user gave this device.
    private static var deviceName: String {
        #if canImport(UIKit)
        return UIDevice.current.name
        #else
        return Host.current().localizedName ?? "mac"
        #endif
    }
}
