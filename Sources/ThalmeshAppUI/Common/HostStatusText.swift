import Foundation
import SwiftUI
import ThalmeshAppCore

/// A host's state in words. The dot next to it is never the only signal.
enum HostStatusText {
    static func text(for state: HostState, now: Date) -> String {
        switch state {
        case .connecting:
            return "Connecting"
        case .online:
            return "Online"
        case .offline(let since):
            let minutes = max(Int(now.timeIntervalSince(since) / 60), 1)
            if minutes >= 60 {
                return "Offline: no answer for \(minutes / 60) h"
            }
            return "Offline: no answer for \(minutes) min"
        }
    }

    static func color(for state: HostState) -> Color {
        switch state {
        case .online:
            return Theme.ok
        case .connecting:
            return Theme.attention
        case .offline:
            return Theme.problem
        }
    }
}
