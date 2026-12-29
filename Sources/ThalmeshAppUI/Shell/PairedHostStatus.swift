import Foundation
import SwiftUI
import ThalmeshAppCore

/// What the hosts lists say about a paired host: its live state when the app connected it, else that it is not
/// connected, then the sentence the host carries (why it is unavailable, or what was lost) when there is one.
@MainActor
enum PairedHostStatus {
    static func text(_ host: PairedHostItem, in model: AppModel, now: Date) -> String {
        let id = HostID(host.scope)
        var words = host.stateText
        if let live = model.hosts[id] {
            words = HostStatusText.text(for: live.state, now: now)
        }
        if let notice = model.hostNotices[id] {
            return "\(words) · \(notice)"
        }
        return words
    }

    /// The dot of a connected host; none for one that is not.
    static func dot(_ host: PairedHostItem, in model: AppModel) -> Color? {
        model.hosts[HostID(host.scope)].map { HostStatusText.color(for: $0.state) }
    }

    /// The hosts the app connected that are not a paired host: the lists show a paired host once, from its item.
    static func unpaired(_ model: AppModel, paired: [PairedHostItem]) -> [HostSummary] {
        let scopes = Set(paired.map(\.scope))
        return model.hosts.values
            .filter { !scopes.contains($0.id.rawValue) }
            .sorted { $0.name < $1.name }
    }
}
