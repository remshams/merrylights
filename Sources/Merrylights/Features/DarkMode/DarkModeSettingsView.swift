import MerryCore
import SwiftUI

/// The settings page. Dark mode is its only topic so far.
struct DarkModeSettingsView: View {
    @Environment(DarkModeStore.self) private var darkMode

    var body: some View {
        @Bindable var darkMode = darkMode
        Form {
            Section {
                PageHeader(title: "Settings", detail: "Let the Mac decide when it's Christmas.")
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
        .formStyle(.grouped)
    }
}
