import MerryCore
import SwiftUI

struct SnowView: View {
    @Environment(SnowStore.self) private var snow

    var body: some View {
        @Bindable var snow = snow
        Form {
            Section {
                PageHeader(title: "Snow", detail: "Shake the pointer like a snow globe and a blizzard comes through.")
                Toggle("Let it snow", isOn: $snow.isOn)
                Slider(value: $snow.amount, in: 0.1...1) {
                    Text("Amount")
                } minimumValueLabel: {
                    Image(systemName: "cloud.sun")
                } maximumValueLabel: {
                    Image(systemName: "cloud.snow.fill")
                }
                .disabled(!snow.isOn)
                Slider(value: $snow.windiness, in: 0...1) {
                    Text("Wind")
                } minimumValueLabel: {
                    Image(systemName: "leaf")
                } maximumValueLabel: {
                    Image(systemName: "wind")
                }
                .disabled(!snow.isOn)
                Toggle(isOn: $snow.settles) {
                    Text("Snow settles")
                    Text("It piles up on windows and at the bottom of the screen, and slides off a window you move.")
                }
                .disabled(!snow.isOn)
            }
            Section {
                Button("Blizzard now", systemImage: "wind.snow") { snow.startSquall() }.disabled(!snow.isOn)
            }
        }
        .formStyle(.grouped)
    }
}
