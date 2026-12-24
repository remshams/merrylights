import MerryCore
import SwiftUI

/// The panel behind the menu bar icon.
struct MenuBarPanel: View {
    @Environment(GarlandStore.self) private var garland
    @Environment(TwinkleStore.self) private var twinkle
    @Environment(SnowStore.self) private var snow
    @Environment(JukeboxStore.self) private var jukebox
    @Environment(SurpriseStore.self) private var surprises
    @Environment(AdventStore.self) private var advent
    @Environment(OccasionStore.self) private var occasions
    @Environment(NightShowStore.self) private var nightShow
    @Environment(\.dismiss) private var dismiss
    /// Opens the main window on a page.
    let open: (MainPage) -> Void

    var body: some View {
        TimelineView(.everyMinute) { timeline in page(on: timeline.date) }
    }

    private func page(on date: Date) -> some View {
        VStack(spacing: Spacing.medium) {
            header(on: date)
            VStack(spacing: Spacing.medium) {
                HStack(spacing: Spacing.small) {
                    PanelSwitch(title: "Lights", charm: .standardBulb, isOn: garland.isOn) { garland.isOn.toggle() }
                    PanelSwitch(title: "Snow", charm: .snowflake, isOn: snow.isOn) { snow.isOn.toggle() }
                    PanelSwitch(title: "Music", charm: .bell, isOn: jukebox.isPlaying) { jukebox.toggle() }
                }
                if let song = jukebox.current { nowPlaying(song) }
                @Bindable var twinkle = twinkle
                Picker("Flashing", selection: $twinkle.twinkle.pattern) {
                    ForEach(TwinklePattern.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                Button {
                    surprises.play(now: .now)
                } label: {
                    Label("Surprise me", systemImage: "gift.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).tint(Paint.cranberry).controlSize(.large)
                if let door = advent.waitingDoor(on: date) {
                    Button {
                        openWindow(on: .advent)
                    } label: {
                        Label("Open door \(door)", systemImage: "door.left.hand.open").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(Paint.pine).controlSize(.large)
                }
                Divider()
                HStack {
                    Button("Workshop…") { openWindow(on: .workshop) }
                    Button("Night show") {
                        dismiss()
                        nightShow.start(now: .now)
                    }
                    Spacer()
                    Button("Quit") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
                }
            }
            .padding([.horizontal, .bottom], Spacing.large)
        }
        .frame(width: 320)
    }

    /// Closes the panel too, because it floats above the window and would cover part of it.
    private func openWindow(on page: MainPage) {
        dismiss()
        open(page)
    }

    private func header(on date: Date) -> some View {
        ZStack(alignment: .top) {
            VillagePicture(village: nightShow.village(on: date))
            LightStrip(size: 20)
            Text(occasions.countdown(on: date))
                .font(TextRole.script(24)).foregroundStyle(Paint.warm)
                .shadow(color: .black, radius: 4, y: 1).padding(.top, Spacing.xLarge + Spacing.small)
        }
        .frame(height: 150).clipped()
    }

    private func nowPlaying(_ song: Song) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "music.note").foregroundStyle(Paint.cranberry)
            Text(song.title).font(TextRole.detail).lineLimit(1)
            Spacer()
            Group {
                Button("Previous song", systemImage: "backward.fill") { jukebox.previous() }
                Button("Next song", systemImage: "forward.fill") { jukebox.next() }
            }
            .labelStyle(.iconOnly).buttonStyle(.borderless)
        }
    }
}

private struct PanelSwitch: View {
    let title: String
    let charm: CharmKind
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                CharmView(charm: .builtIn(charm), isLit: isOn, size: 40).saturation(isOn ? 1 : 0.2)
                Text(title).font(TextRole.caption)
            }
            .padding(.vertical, Spacing.small)
            .frame(maxWidth: .infinity)
            .background(
                isOn ? Paint.gold.opacity(Emphasis.border) : .primary.opacity(Emphasis.restingFill),
                in: .rect(cornerRadius: CornerRadius.medium)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}
