/// A page of a chat's lines, oldest first.
public struct LinePage: Hashable, Sendable {
    public var lines: [ChatLine]
    /// There are older lines before the first one.
    public var hasOlder: Bool

    public init(lines: [ChatLine], hasOlder: Bool) {
        self.lines = lines
        self.hasOlder = hasOlder
    }
}
