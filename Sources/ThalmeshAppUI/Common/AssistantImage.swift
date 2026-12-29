import SwiftUI

extension EnvironmentValues {
    /// The picture of the assistant, set by the app from the one a paired host offered. Without one the avatar
    /// draws the assistant's initial on a gradient.
    @Entry public var assistantImage: Image?
}
