/// The "Where" cell of the permission card: a host may put a plain-words prefix before the place, as in
/// "Outside its folders: ~/shared/logs". Only the place itself is shown verbatim, in monospace.
struct PermissionPlace: Equatable {
    /// Plain words before the place, with their colon; empty when there are none.
    let prefix: String
    let value: String

    init(_ place: String) {
        // A path can hold ": " too ("~/notes: draft.md"); only plain words count as a prefix.
        if let separator = place.range(of: ": "),
           !place[..<separator.lowerBound].contains(where: { $0 == "/" || $0 == "~" || $0 == "." }) {
            prefix = String(place[..<separator.lowerBound]) + ":"
            value = String(place[separator.upperBound...])
        } else {
            prefix = ""
            value = place
        }
    }
}
