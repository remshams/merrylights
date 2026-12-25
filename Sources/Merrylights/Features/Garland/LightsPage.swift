import MerryCore
import SwiftUI

/// How the lights flash and where they hang.
struct LightsPage: View {
    @Environment(GarlandStore.self) private var garland
    @Environment(TwinkleStore.self) private var twinkle
    @Environment(ListeningStore.self) private var listening

    var body: some View {
        @Bindable var garland = garland
        @Bindable var listening = listening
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
                            LightStrip(twinkle: sample(of: pattern), size: 18)
                                .frame(width: 118, height: 30).clipped()
                        }
                    }
                }
                Slider(value: tempo, in: 0...1) {
                    Text("Tempo")
                } minimumValueLabel: {
                    Image(systemName: "tortoise")
                } maximumValueLabel: {
                    Image(systemName: "hare")
                }
                Toggle(isOn: $listening.isOn) {
                    Text("Sing along with other apps")
                    Text(listeningDetail)
                }
                .disabled(twinkle.twinkle.pattern != .singAlong && !listening.isOn)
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
                    if isEditing {
                        garland.holdFadedOpacity()
                    } else {
                        garland.releaseFadedOpacity(at: UptimeClock.now)
                    }
                }
                // The slider can't report that the user let go once the page is gone.
                .onDisappear { garland.releaseFadedOpacity(at: UptimeClock.now) }
                Toggle(isOn: $garland.isRetro) {
                    Text("1995 pixels")
                    Text("Draws every charm as a 32-pixel icon in 216 colors.")
                }
            }
        }
        .formStyle(.grouped)
    }

    /// The user's twinkle with another pattern. It keeps the place in the pattern, so it doesn't jump with the slider.
    private func sample(of pattern: TwinklePattern) -> Twinkle {
        var sample = twinkle.twinkle
        sample.pattern = pattern
        return sample
    }

    /// Passes the time along, because the pattern goes on from where it is.
    private var tempo: Binding<Double> {
        Binding {
            twinkle.twinkle.tempo
        } set: {
            twinkle.twinkle.setTempo($0, at: .now)
        }
    }

    /// Passes the time along, because a change also starts the fade preview.
    private var fadedOpacity: Binding<Double> {
        Binding {
            garland.fadedOpacity
        } set: {
            garland.setFadedOpacity($0, at: UptimeClock.now)
        }
    }

    private var listeningDetail: String {
        if listening.hasFailed { return "macOS can't share its sound right now. Turn this off and on to try again." }
        if listening.isOn {
            return
                "Play some music. Merrylights listens only while another app plays, no app uses a microphone and your Mac isn't muted. macOS shows its recording indicator meanwhile. If the lights ignore the music, allow Merrylights in System Settings under Privacy & Security, Screen & System Audio Recording, then turn this off and on again."
        }
        return
            "With \"Sing along\", the lights follow whatever your Mac plays while the music box is silent. macOS asks for your permission when you turn this on. Merrylights only listens for musical notes. It doesn't record, save or send any sound, music or speech."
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
