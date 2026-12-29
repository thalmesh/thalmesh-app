import Foundation
import Observation

/// The steps of pairing over a `PairingService`, without any view: names, then the commitment, then the code,
/// then done. A refused step stays where it is with the service's sentence in `error`; pasted text is trimmed.
@MainActor
@Observable
public final class PairingFlow {
    public private(set) var step: PairingStep = .names
    /// Why the last action was refused, as a sentence; nil after an action that worked.
    public private(set) var error: String?
    /// True while the service works on an action; the buttons wait.
    public private(set) var isWorking = false

    public let service: any PairingService
    private var resumed = false

    public init(service: any PairingService) {
        self.service = service
    }

    /// Carries on with a pairing that is in progress, for example after a restart. Only once, and only from the
    /// first step.
    public func resume() async {
        guard !resumed, step == .names else {
            return
        }
        resumed = true
        await run {
            if let pending = try await self.service.pending() {
                self.step = pending
            }
        }
    }

    public func begin(scope: String, node: String) async {
        let scope = Self.trimmed(scope)
        let node = Self.trimmed(node)
        await run {
            let text = try await self.service.start(scope: scope, node: node)
            self.step = .commitment(scope: scope, text: text)
        }
    }

    public func paste(challenge: String) async {
        guard case .commitment(let scope, _) = step else {
            return
        }
        await run {
            let shown = try await self.service.reveal(challenge: Self.trimmed(challenge))
            self.step = .code(scope: scope, request: shown.request, code: shown.code)
        }
    }

    public func paste(bundle: String) async {
        guard case .code = step else {
            return
        }
        await run {
            self.step = .done(try await self.service.complete(bundle: Self.trimmed(bundle)))
        }
    }

    /// Abandons the pairing and goes back to the first step.
    public func cancel() async {
        await run {
            try await self.service.cancel()
        }
        step = .names
    }

    /// The device's node id made from its name: lowercase letters, digits and single dashes, "device" when
    /// nothing is left.
    public static func nodeID(fromDeviceName name: String) -> String {
        var id = ""
        for scalar in name.lowercased().unicodeScalars {
            if ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar) {
                id.unicodeScalars.append(scalar)
            } else if !id.isEmpty, !id.hasSuffix("-") {
                id += "-"
            }
        }
        while id.hasSuffix("-") {
            id.removeLast()
        }
        return id.isEmpty ? "device" : id
    }

    private func run(_ action: @MainActor () async throws -> Void) async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await action()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
