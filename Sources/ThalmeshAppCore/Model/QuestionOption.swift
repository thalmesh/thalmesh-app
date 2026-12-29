/// One option of a question item.
public struct QuestionOption: Hashable, Sendable, Identifiable, Codable {
    /// Its number in the item, from 1.
    public let n: Int
    public var label: String
    /// A longer explanation, may be empty.
    public var detail: String

    public init(n: Int, label: String, detail: String = "") {
        self.n = n
        self.label = label
        self.detail = detail
    }

    public var id: Int { n }
}
