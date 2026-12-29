import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension Color {
    /// A colour that is `light` in the light appearance and `dark` in the dark one (0xRRGGBB).
    init(light: UInt32, dark: UInt32) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: Self.component(hex, 16), green: Self.component(hex, 8), blue: Self.component(hex, 0), alpha: 1)
        })
        #else
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(red: Self.component(hex, 16), green: Self.component(hex, 8), blue: Self.component(hex, 0), alpha: 1)
        })
        #endif
    }

    /// One 8-bit channel of 0xRRGGBB, as 0...1.
    private static func component(_ hex: UInt32, _ shift: UInt32) -> CGFloat {
        CGFloat((hex >> shift) & 0xFF) / 255
    }
}
