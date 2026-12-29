import SwiftUI

extension View {
    /// Writes this view's height into `height` whenever it changes. Views nested inside may measure
    /// themselves the same way; each reports only its own height.
    func measuredHeight(_ height: Binding<CGFloat>) -> some View {
        onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { new in
            height.wrappedValue = new
        }
    }
}
