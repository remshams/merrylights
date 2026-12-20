import MerryCore
import SwiftUI

struct SnowPage: View {
    @Environment(SnowStore.self) private var snow

    var body: some View {
        @Bindable var snow = snow
        Form {
            Section {
                PageHeader(
                    title: "Snow",
                    detail: snow.isCalm
                        ? "The snow is calm. Shaking the pointer does nothing."
                        : "Shake the pointer like a snow globe and a blizzard comes through.")
                Toggle("Let it snow", isOn: $snow.isOn)
                Toggle(isOn: $snow.isCalm) {
                    Text("Calm snow")
                    Text(
                        "For anyone who gets seasick in a snow globe. A few small flakes fall straight down at the sides of the screen, in the night show too. No wind, no blizzards, and snow on a window you shake just fades away."
                    )
                }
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
                .disabled(!snow.isOn || snow.isCalm)
                Toggle(isOn: $snow.settles) {
                    Text("Snow settles")
                    Text(
                        "It piles up on windows and at the bottom of the screen. Shake a window to knock the snow off, like your boots at the door. Sweep the ground with a fast pointer, and it flies too."
                    )
                }
                .disabled(!snow.isOn)
            }
            Section {
                Button("Blizzard now", systemImage: "wind.snow") { snow.startSquall() }
                    .disabled(!snow.isOn || snow.isCalm)
            }
        }
        .formStyle(.grouped)
    }
}
