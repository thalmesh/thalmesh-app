/// The pictures of the assistant the paired hosts offered, at most one per paired scope. A picture is cosmetic:
/// one that cannot be read back counts as none.
public protocol AssistantPictureStore: Sendable {
    /// Keeps `picture` for `scope`, replacing the one it had.
    func set(_ picture: AssistantPicture, forScope scope: String) throws

    /// Forgets the picture of `scope`. Does nothing when it has none.
    func remove(scope: String) throws

    /// The picture of `scope`, nil when it has none.
    func picture(forScope scope: String) -> AssistantPicture?
}

extension AssistantPictureStore {
    /// The picture of the first scope in `scopes` that has one, nil when none has. Pass the scopes in the order of
    /// the hosts list.
    public func current(scopes: [String]) -> AssistantPicture? {
        for scope in scopes {
            if let picture = picture(forScope: scope) {
                return picture
            }
        }
        return nil
    }
}
