import MerryCore
import SwiftUI

struct NightShowSettingsView: View {
    @Environment(NightShowStore.self) private var show

    var body: some View {
        @Bindable var show = show
        Form {
            Section {
                PageHeader(
                    title: "Night show",
                    detail: "A winter night fills the screen, with your garland around it. Any key ends it.")
                VillagePicture()
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: CornerRadius.medium))
                Button("Start the show", systemImage: "moon.stars.fill") { show.start(now: .now) }
                    .buttonStyle(.borderedProminent).tint(Paint.cranberry).controlSize(.large)
                TextField("Greeting", text: $show.greeting)
                Picker("Start by itself", selection: $show.idleMinutes) {
                    ForEach(NightShowStore.idleChoices, id: \.self) { minutes in
                        Text(minutes.map { "After \($0) minutes" } ?? "Never").tag(minutes)
                    }
                }
                Text("It waits while a video or a call keeps the display awake.").font(TextRole.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

/// The village as a still picture with living lights.
struct VillagePicture: View {
    var body: some View {
        ZStack {
            Canvas { context, size in VillageArt.drawBackdrop(size: size, in: context) }
            TimelineView(.animation(minimumInterval: 1.0 / 15)) { timeline in
                Canvas { context, size in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    VillageArt.drawStars(size: size, time: time, in: context)
                    VillageArt.drawLife(size: size, time: time, in: context)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
