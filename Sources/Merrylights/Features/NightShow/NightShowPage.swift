import MerryCore
import SwiftUI

struct NightShowPage: View {
    @Environment(NightShowStore.self) private var show

    var body: some View {
        TimelineView(.everyMinute) { timeline in page(on: timeline.date) }
    }

    private func page(on date: Date) -> some View {
        @Bindable var show = show
        return Form {
            Section {
                PageHeader(
                    title: "Night show",
                    detail: "A winter night fills the screen, with your garland around it. Any key ends it.")
                VillagePicture(village: show.village(on: date))
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: CornerRadius.medium))
                Button("Start the show", systemImage: "moon.stars.fill") { show.start(now: .now) }
                    .buttonStyle(.borderedProminent).tint(Paint.cranberry).controlSize(.large)
                TextField("Greeting", text: $show[greetingOn: date])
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
