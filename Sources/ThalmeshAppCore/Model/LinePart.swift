/// One paragraph of a line. The assistant answers in labelled parts when one answer covers separate areas
/// (for example a work part and a private part); every other line is one part without a label.
public struct LinePart: Hashable, Sendable, Codable {
    /// Shown above the text, e.g. "Work"; nil for none.
    public var label: String?
    /// Picks the part's accent; the label itself stays the visible signal.
    public var tone: Tone
    public var text: String

    public init(label: String? = nil, tone: Tone = .plain, text: String) {
        self.label = label
        self.tone = tone
        self.text = text
    }

    /// The accent of a labelled part.
    public enum Tone: String, Hashable, Sendable, Codable {
        case plain
        case accent
        case attention
    }
}
