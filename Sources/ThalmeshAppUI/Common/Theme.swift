import SwiftUI

/// The app's colours: one accent (a teal), one attention colour, and panels. Each pair is light and dark and
/// follows the system appearance. Meaning is never carried by colour alone; every use has a text or a shape.
enum Theme {
    static let accent = Color(light: 0x0B6B73, dark: 0x4CC3CC)
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x04282B)
    static let attention = Color(light: 0x8A4B00, dark: 0xF1B565)
    static let onAttention = Color(light: 0xFFFFFF, dark: 0x2A1700)
    static let problem = Color(light: 0xA3261F, dark: 0xFF8D85)
    static let ok = Color(light: 0x1D6B3A, dark: 0x6FD28F)
    static let panel = Color(light: 0xFFFFFF, dark: 0x1E242A)
    static let panelQuiet = Color(light: 0xECEEF0, dark: 0x262D34)
    static let outline = Color(light: 0xD9DDE1, dark: 0x323A43)
    static let mine = Color(light: 0xD3ECE9, dark: 0x164B50)
    static let onMine = Color(light: 0x0A2A2C, dark: 0xE6F7F8)

    /// The minimum size of anything the user taps.
    static let target: CGFloat = 44
}
