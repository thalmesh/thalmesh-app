/// One item of a question, with its options. The user may always write an own answer instead.
public struct QuestionItem: Hashable, Sendable, Identifiable, Codable {
    /// Its number in the question, from 1.
    public let n: Int
    /// A short heading, may be empty.
    public var header: String
    public var text: String
    public var multiSelect: Bool
    public var options: [QuestionOption]

    public init(n: Int, header: String = "", text: String, multiSelect: Bool = false, options: [QuestionOption]) {
        self.n = n
        self.header = header
        self.text = text
        self.multiSelect = multiSelect
        self.options = options
    }

    public var id: Int { n }
}
