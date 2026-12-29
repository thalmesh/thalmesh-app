import SwiftUI

extension EnvironmentValues {
    /// The picture of the assistant, set by the app from its asset catalog. Without one the avatar draws the
    /// assistant's initial on a gradient.
    @Entry public var assistantImage: Image?
}
