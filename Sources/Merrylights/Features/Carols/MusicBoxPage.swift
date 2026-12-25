import AppKit
import MerryCore
import SwiftUI
import UniformTypeIdentifiers

struct MusicBoxPage: View {
    /// Whether Tab goes to buttons and checkboxes, which "Keyboard navigation" in macOS's settings decides.
    var tabReachesButtons = NSApplication.shared.isFullKeyboardAccessEnabled
    @Environment(JukeboxStore.self) private var jukebox
    @State private var isImporting = false

    var body: some View {
        TimelineView(.everyMinute) { timeline in page(on: timeline.date) }
    }

    private func page(on date: Date) -> some View {
        @Bindable var jukebox = jukebox
        return Form {
            Section {
                PageHeader(
                    title: "Music box",
                    detail:
                        "Old carols and songs for New Year, played note by note. Choose \"Sing along\" under Lights and the lights follow the tune."
                )
                HStack(spacing: Spacing.medium) {
                    Button("Previous song", systemImage: "backward.fill") { jukebox.previous() }
                        .disabled(jukebox.current == nil)
                    Button(
                        jukebox.isPlaying ? "Pause" : "Play",
                        systemImage: jukebox.isPlaying ? "pause.fill" : "play.fill"
                    ) {
                        jukebox.toggle()
                    }
                    .buttonStyle(.borderedProminent).tint(Paint.cranberry)
                    Button("Next song", systemImage: "forward.fill") { jukebox.next() }.disabled(jukebox.current == nil)
                    Text(jukebox.current?.title ?? "Silent").font(TextRole.heading).lineLimit(1)
                    Spacer()
                }
                Slider(value: $jukebox.volume, in: 0...1) {
                    Text("Volume")
                } minimumValueLabel: {
                    Image(systemName: "speaker")
                } maximumValueLabel: {
                    Image(systemName: "speaker.wave.3")
                }
                Picker("Instrument", selection: $jukebox.instrument) {
                    ForEach(Instrument.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle("Shuffle", isOn: $jukebox.shuffles)
                Toggle("Play during the night show", isOn: $jukebox.playsInNightShow)
                Toggle("Keep the Christmas songs after 26 December", isOn: $jukebox.keepsChristmas)
            }
            ForEach(jukebox.occasions(on: date), id: \.self) { occasion in
                Section {
                    LazyFormRows(items: jukebox.songs(of: occasion), buildsAll: tabReachesButtons) { song in
                        SongRow(song: song).resting(jukebox.rests(song, on: date))
                    }
                } header: {
                    Text("\(occasion.name) songs")
                    if !jukebox.playsByItself(occasion, on: date) {
                        Text("The grey ones play by themselves again during \(occasion.name). A click plays one now.")
                    }
                }
            }
            Section("Your songs") {
                // Without songs, the form would show an empty row.
                if !jukebox.ownSongs.isEmpty {
                    LazyFormRows(items: jukebox.ownSongs, buildsAll: tabReachesButtons) { SongRow(song: $0) }
                }
                if let problem = jukebox.problem { Text(problem).foregroundStyle(.red) }
                Button("Add a MIDI file…", systemImage: "plus") { isImporting = true }
            }
        }
        .formStyle(.grouped)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.midi], allowsMultipleSelection: true) {
            result in
            switch result {
            case .success(let urls): for url in urls { jukebox.addFile(url) }
            case .failure(let error): jukebox.problem = error.localizedDescription
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            for url in urls { jukebox.addFile(url) }
            return !urls.isEmpty
        }
    }
}

private struct SongRow: View {
    @Environment(JukeboxStore.self) private var jukebox
    let song: Song

    var body: some View {
        let isCurrent = jukebox.current == song
        let isPlaying = isCurrent && jukebox.isPlaying
        HStack(spacing: Spacing.medium) {
            Toggle(
                "In the playlist", isOn: .init(get: { jukebox.isEnabled(song) }, set: { jukebox.setEnabled(song, $0) })
            )
            .toggleStyle(.checkbox).labelsHidden()
            .accessibilityLabel("\(song.title) in the playlist")
            VStack(alignment: .leading, spacing: 0) {
                Text(song.title).fontWeight(isCurrent ? .semibold : .regular)
                Text(song.origin).font(TextRole.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if case .file = song {
                Button("Remove \(song.title)", systemImage: "trash") { jukebox.removeFile(song) }.labelStyle(.iconOnly)
                    .buttonStyle(
                        .borderless)
            }
            Button(
                "\(isPlaying ? "Pause" : "Play") \(song.title)",
                systemImage: isPlaying ? "pause.circle.fill" : isCurrent ? "play.circle.fill" : "play.circle"
            ) {
                if isCurrent { jukebox.toggle() } else { jukebox.play(song) }
            }
            .labelStyle(.iconOnly).buttonStyle(.borderless).imageScale(.large)
            .foregroundStyle(isCurrent ? Paint.cranberry : .secondary)
        }
    }
}

extension UTType {
    fileprivate static let midi = UTType("public.midi-audio") ?? .audio
}
