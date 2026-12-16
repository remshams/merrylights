import SwiftUI

/// The spacing scale for padding and stacks, in points.
enum Spacing {
    static let xSmall: CGFloat = 4
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let xLarge: CGFloat = 24
}

enum CornerRadius {
    static let small: CGFloat = 6
    static let medium: CGFloat = 12
    static let large: CGFloat = 18
}

enum TextRole {
    static let display = script(34)
    static let door = script(30)
    static let title = Font.title2.weight(.semibold)
    static let heading = Font.headline
    static let body = Font.body
    static let detail = Font.callout
    static let caption = Font.caption

    /// The handwriting of greetings and door numbers.
    static func script(_ size: CGFloat) -> Font { .custom("SnellRoundhand-Black", size: size) }
}

/// The look of a selected card.
enum Emphasis {
    static let selectedFill = 0.16
    static let restingFill = 0.06
    static let border = 0.25
}
