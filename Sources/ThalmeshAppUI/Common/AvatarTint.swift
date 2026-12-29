import ThalmeshAppCore

/// The colour of a chat's avatar disc, derived from the chat id so it is the same on every launch and device.
enum AvatarTint {
    /// A hue in 0..<1. FNV-1a over the id's text: unlike `hashValue` it does not change between runs.
    static func hue(for chat: ChatID) -> Double {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in chat.description.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100_0000_01b3
        }
        return Double(hash % 360) / 360
    }
}
