import MerryCore
import SwiftUI

/// How the lights flash and where they hang.
struct LightsView: View {
    @Environment(GarlandStore.self) private var garland
    @Environment(TwinkleStore.self) private var twinkle
    @State private var loginProblem: String?
    @State private var opensAtLogin = LoginItem.isEnabled

    var body: some View {
        @Bindable var garland = garland
        @Bindable var twinkle = twinkle
        Form {
            Section {
                PageHeader(
                    title: "Lights",
                    detail:
                        "Pick how they flash. No setting goes above two flashes a second, which is safe for photosensitive eyes."
                )
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: Spacing.small)], spacing: Spacing.small)
                {
                    ForEach(TwinklePattern.allCases, id: \.self) { pattern in
                        ChoiceCard(
                            title: pattern.name, detail: pattern.blurb, isSelected: twinkle.twinkle.pattern == pattern
                        ) {
                            twinkle.twinkle.pattern = pattern
                        } picture: {
                            LightStrip(twinkle: Twinkle(pattern: pattern, tempo: twinkle.twinkle.tempo), size: 18)
                                .frame(width: 118, height: 30).clipped()
                        }
                    }
                }
                Slider(value: $twinkle.twinkle.tempo, in: 0...1) {
                    Text("Tempo")
                } minimumValueLabel: {
                    Image(systemName: "tortoise")
                } maximumValueLabel: {
                    Image(systemName: "hare")
                }
            }
            Section("On screen") {
                Toggle("Show the garland", isOn: $garland.isOn)
                Slider(value: $garland.size, in: GarlandStore.sizes) {
                    Text("Size")
                } minimumValueLabel: {
                    CharmView(charm: .builtIn(.standardBulb), size: 14)
                } maximumValueLabel: {
                    CharmView(charm: .builtIn(.standardBulb), size: 26)
                }
                Picker("Hang the garland", selection: $garland.level) {
                    ForEach(GarlandLevel.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                Toggle(isOn: $garland.stepsAside) {
                    Text("Step aside for the pointer")
                    Text("Charms near the pointer turn see-through. Clicks always go to what is behind them.")
                }
                Toggle(isOn: $garland.isRetro) {
                    Text("1995 pixels")
                    Text("Draws every charm as a 32-pixel icon in 216 colors.")
                }
            }
            Section("App") {
                Toggle("Open Merrylights at login", isOn: $opensAtLogin)
                    .onChange(of: opensAtLogin) { _, isEnabled in setLogin(isEnabled) }
                if let loginProblem { Text(loginProblem).font(TextRole.caption).foregroundStyle(.red) }
            }
        }
        .formStyle(.grouped)
    }

    private func setLogin(_ isEnabled: Bool) {
        guard isEnabled != LoginItem.isEnabled else { return }
        do {
            try LoginItem.setEnabled(isEnabled)
            loginProblem = nil
        } catch {
            loginProblem = "macOS refused the change. \(error.localizedDescription)"
            opensAtLogin = LoginItem.isEnabled
        }
    }
}
