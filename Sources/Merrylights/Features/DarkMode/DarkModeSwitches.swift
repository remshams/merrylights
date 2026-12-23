import MerryCore
import SwiftUI

/// Lets dark mode switch the decorations.
struct DarkModeSwitches: View {
    @Environment(DarkModeStore.self) private var darkMode

    var body: some View {
        @Bindable var darkMode = darkMode
        Toggle(isOn: $darkMode.isFollowed) {
            Text("Follow dark mode")
            Text(
                "Dark mode turns on what you choose below, light mode turns it off. Your own switch holds until the mode changes or the app starts again."
            )
        }
        Group {
            Toggle("Switch the lights", isOn: $darkMode[switches: .lights])
            Toggle("Switch the snow", isOn: $darkMode[switches: .snow])
        }
        .disabled(!darkMode.isFollowed)
    }
}
