import ThalmeshAppCore

/// How the permission card orders and words the lengths a host offers.
enum PermissionChoices {
    /// Shortest first; "once" is the shortest. Equal lengths keep their order.
    static func ordered(_ choices: [PermissionLength]) -> [PermissionLength] {
        choices.enumerated()
            .sorted { a, b in
                let (x, y) = (minutes(a.element), minutes(b.element))
                return x == y ? a.offset < b.offset : x < y
            }
            .map(\.element)
    }

    /// The longest choice: the primary button.
    static func primary(_ choices: [PermissionLength]) -> PermissionLength? {
        ordered(choices).last
    }

    /// The "How long" cell: the shortest choice in words ("Once", "1 hour").
    static func shortestText(_ choices: [PermissionLength]) -> String {
        guard let shortest = ordered(choices).first else {
            return "Once"
        }
        let words = shortest.allowTitle.dropFirst("Allow ".count)
        return words.prefix(1).uppercased() + words.dropFirst()
    }

    private static func minutes(_ length: PermissionLength) -> Int {
        switch length {
        case .once:
            return 0
        case .minutes(let minutes):
            return minutes
        }
    }
}
