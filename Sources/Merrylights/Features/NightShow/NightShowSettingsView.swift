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
    var body: some View { VillageLights().accessibilityHidden(true) }
}

private struct VillageLights: NSViewRepresentable {
    func makeNSView(context: Context) -> SpriteView {
        let backdrop = VillageBackdrop()
        return SpriteView { size, date in
            var batch = SpriteBatch()
            let time = date.timeIntervalSinceReferenceDate
            VillageArt.addStars(to: &batch, size: size, time: time)
            VillageArt.addLife(to: &batch, size: size, time: time)
            return [backdrop.batch(size: size), batch]
        }
    }

    func updateNSView(_ view: SpriteView, context: Context) {}
}

/// The parts of the village that stand still, as one image. It is in the same frame as the lights, because light only
/// adds up with what is drawn before it.
final class VillageBackdrop {
    private var drawn: (size: CGSize, batch: SpriteBatch)?

    func batch(size: CGSize) -> SpriteBatch {
        if let drawn, drawn.size == size { return drawn.batch }
        let image = Canvas { context, size in VillageArt.drawBackdrop(size: size, in: context) }.cgImage(size: size)
        let sheet = image.flatMap { SpriteSheet([$0], width: $0.width, height: $0.height) }
        let batch = SpriteBatch(sprites: [.image(0, in: CGRect(origin: .zero, size: size))], sheet: sheet)
        drawn = (size, batch)
        return batch
    }
}
