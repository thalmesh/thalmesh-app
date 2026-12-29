/// Lines kept on the device between launches, so a chat shows its tail the moment it opens, before the host
/// answers. Reads are synchronous on purpose: the kept tail is small and is drawn in the same pass as the
/// screen. A store on disk seals what it writes.
public protocol LineCache: Sendable {
    /// The kept lines of a chat, oldest first; empty when none.
    func load(_ chat: ChatID) -> [ChatLine]

    /// Replaces the kept lines of a chat. Implementations keep only the newest few.
    func save(_ lines: [ChatLine], for chat: ChatID)
}
