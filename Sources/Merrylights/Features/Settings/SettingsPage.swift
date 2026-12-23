import SwiftUI

/// The settings that no other page owns.
struct SettingsPage: View {
    var body: some View {
        Form {
            Section {
                PageHeader(title: "Settings", detail: "Let the Mac decide when it's Christmas.")
                OccasionPicker()
                DarkModeSwitches()
            }
        }
        .formStyle(.grouped)
    }
}
