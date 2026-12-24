import SwiftUI

extension View {
    /// The look of what belongs to another occasion. A click still plays it, so it isn't disabled.
    func resting(_ rests: Bool) -> some View {
        saturation(rests ? 0.2 : 1).opacity(rests ? 0.55 : 1)
    }
}
