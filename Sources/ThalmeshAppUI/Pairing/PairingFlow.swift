import Foundation
import Observation
import ThalmeshAppCore

/// The steps of pairing over a `PairingService`, without any view: names, then the commitment, then the code,
/// then done. A refused step shows the service's sentence in `error`; pasted text is trimmed. One action runs at
/// a time: a second one while the first works is ignored.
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

    /// Abandons the pairing and goes back to the first step. When the service could not cancel, the flow stays
    /// where it is with the sentence in `error`.
    public func cancel() async {
        await run {
            try await self.service.cancel()
            self.step = .names
        }
    }

    /// The device's node id made from its name and `suffix`: lowercase letters, digits and single dashes. The
    /// suffix tells apart devices with the same name ("iPhone" is what every iPhone reports since iOS 16).
    public static func nodeID(fromDeviceName name: String, suffix: String) -> String {
        let tail = slug(suffix)
        // Node ids are 1 to 32 characters: the name part gives way to the suffix.
        let room = tail.isEmpty ? maxNodeIDLength : maxNodeIDLength - tail.count - 1
        var head = String(slug(name).prefix(max(room, 0)))
        while head.hasSuffix("-") {
            head.removeLast()
        }
        let id = [head, tail].filter { !$0.isEmpty }.joined(separator: "-")
        return id.isEmpty ? "device" : String(id.prefix(maxNodeIDLength))
    }

    /// The longest node id the library accepts.
    static let maxNodeIDLength = 32

    /// Lowercase letters and digits, with one dash for each run of anything else, no dash at either end.
    private static func slug(_ text: String) -> String {
        var id = ""
        for scalar in text.lowercased().unicodeScalars {
            if ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar) {
                id.unicodeScalars.append(scalar)
            } else if !id.isEmpty, !id.hasSuffix("-") {
                id += "-"
            }
        }
        while id.hasSuffix("-") {
            id.removeLast()
        }
        return id
    }

    /// Four random lowercase letters and digits for `nodeID(fromDeviceName:suffix:)`.
    public static func randomSuffix() -> String {
        let characters = Array("abcdefghijklmnopqrstuvwxyz0123456789")
        return String((0..<4).map { _ in characters.randomElement() ?? "a" })
    }

    private func run(_ action: @MainActor () async throws -> Void) async {
        guard !isWorking else {
            return
        }
        isWorking = true
        defer { isWorking = false }
        do {
            try await action()
            error = nil
        } catch {
            self.error = error.localizedDescription
            await followService()
        }
    }

    /// After a refused step, goes to where the service's pairing stands: back to the first step when the pairing
    /// is gone (expired, cancelled elsewhere), so the user is never stuck on a step that cannot work any more.
    /// The sentence stays.
    private func followService() async {
        guard step != .names, !isDone else {
            return
        }
        do {
            step = try await service.pending() ?? .names
        } catch {
            // The service cannot say; stay on the step with the first sentence.
        }
    }

    private var isDone: Bool {
        if case .done = step {
            return true
        }
        return false
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
