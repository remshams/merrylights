import MerryCore
import SwiftUI

/// How the lights flash and where they hang.
struct LightsView: View {
    @Environment(GarlandStore.self) private var garland
    @Environment(TwinkleStore.self) private var twinkle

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
                Toggle(isOn: $garland.followsDarkMode) {
                    Text("Follow dark mode")
                    Text(
                        "Dark mode turns the garland on, light mode turns it off. Your own switch holds until the mode changes or the app starts again."
                    )
                }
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
                    Text(
                        "The side of the garland under the pointer fades. Clicks always go to what is behind it."
                    )
                }
                LabeledContent {
                    ShortcutRecorder(shortcut: $garland.fadeShortcut, isRecording: $garland.isRecordingFadeShortcut)
                } label: {
                    Text("Hold to fade the garland")
                    Text(fadeShortcutDetail)
                }
                Slider(value: fadedOpacity, in: GarlandStore.fadedOpacities) {
                    Text("Opacity when faded")
                    Text(
                        "For the pointer and the keys. The garland shows it while you hold the slider, even with the lights off."
                    )
                } minimumValueLabel: {
                    Image(systemName: "eye.slash")
                } maximumValueLabel: {
                    Image(systemName: "eye")
                } onEditingChanged: { isEditing in
                    if isEditing { garland.holdFadedOpacity() } else { garland.releaseFadedOpacity(at: FadeClock.now) }
                }
                // The slider can't report that the user let go once the page is gone.
                .onDisappear { garland.releaseFadedOpacity(at: FadeClock.now) }
                Toggle(isOn: $garland.isRetro) {
                    Text("1995 pixels")
                    Text("Draws every charm as a 32-pixel icon in 216 colors.")
                }
            }
        }
        .formStyle(.grouped)
    }

    /// Passes the time along, because a change also starts the fade preview.
    private var fadedOpacity: Binding<Double> {
        Binding {
            garland.fadedOpacity
        } set: {
            garland.setFadedOpacity($0, at: FadeClock.now)
        }
    }

    private var fadeShortcutDetail: String {
        if garland.isRecordingFadeShortcut {
            // `Shortcut.init?` refuses keys with fewer, because other apps use those.
            return "Hold at least two of ⌃, ⌥ and ⌘ and press a key. Escape cancels."
        }
        if garland.isFadeShortcutTaken { return "Another app already uses these keys. Click to record others." }
        if garland.fadeSwitch.isLocked {
            return "The garland stays faded until you press these keys again. Click to record others."
        }
        return
            "While you hold these keys, every charm on every screen turns see-through. Tap them twice to keep it that way until the next press. Click to record others."
    }
}
