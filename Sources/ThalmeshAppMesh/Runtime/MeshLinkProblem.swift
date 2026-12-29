import Foundation

/// The sentences the hosts lists show when a paired host cannot connect or lost data.
enum MeshLinkProblem {
    /// Said next to a host whose runtime had to set damaged databases aside.
    static let recovered = "Some local data of this host was damaged and set aside. Unsent messages may be lost."

    /// Why the host with this error cannot connect, and what to do. A host that cannot be set up is repaired by
    /// removing it and pairing again.
    static func text(for error: Error) -> String {
        guard let error = error as? MeshRuntimeError else {
            let reason = error.localizedDescription.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
            return "Cannot connect: \(reason). Remove the host and pair again if this stays."
        }
        switch error {
        case .noHubCA:
            return "Cannot connect: this pairing carries no hub CA. Remove the host and pair again."
        case .noHub:
            return "Cannot connect: this pairing has no hub address. Remove the host and pair again."
        case .noCredential, .noIdentityKey, .badRootKey, .unreadableEpochKey:
            return "Cannot connect: this device's keys for the host are missing or unreadable. "
                + "Remove the host and pair again."
        }
    }
}
