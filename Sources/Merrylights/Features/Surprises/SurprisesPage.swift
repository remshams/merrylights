import MerryCore
import SwiftUI

struct SurprisesPage: View {
    @Environment(SurpriseStore.self) private var surprises

    var body: some View {
        TimelineView(.everyMinute) { timeline in page(on: timeline.date) }
    }

    private func page(on date: Date) -> some View {
        @Bindable var surprises = surprises
        return Form {
            Section {
                PageHeader(title: "Surprises", detail: "They happen on their own now and then. Spoilers below.")
                Picker("How often", selection: $surprises.pace) {
                    ForEach(SurprisePace.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                Toggle("Keep the Christmas surprises after 26 December", isOn: $surprises.keepsChristmas)
                Button("Surprise me", systemImage: "gift.fill") { surprises.play(now: .now) }
                    .buttonStyle(.borderedProminent).tint(Paint.cranberry)
            } footer: {
                Text(
                    "In the way? Click it, press Escape or use the fade shortcut. Nobody can click on a star, so lights in the sky need a key."
                )
            }
            ForEach(SurpriseCategory.allCases, id: \.self) { category in
                let turnsUp = surprises.turnsUp(category, on: date)
                Section {
                    cards(category).resting(!turnsUp)
                } header: {
                    Text(category.name)
                    if !turnsUp, let occasion = category.occasion {
                        Text("They turn up by themselves during \(occasion.name). A click plays one now.")
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func cards(_ category: SurpriseCategory) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: Spacing.small)], spacing: Spacing.small) {
            ForEach(Surprise.allCases.filter { $0.category == category }, id: \.self) { surprise in
                ChoiceCard(
                    title: surprise.name, detail: surprise.blurb,
                    isSelected: surprises.performance?.surprise == surprise
                ) {
                    surprises.play(surprise, now: .now)
                } picture: {
                    Emblem(show: surprise.show)
                }
            }
        }
    }
}

/// The picture on a surprise's card, as big as a charm on the other pages.
private struct Emblem: View {
    private static let size: CGFloat = 36
    let show: any SurpriseShow.Type

    var body: some View {
        Canvas { context, canvas in
            context.picture(at: CGPoint(x: canvas.width / 2, y: canvas.height / 2), size: Self.size) {
                show.emblem($0)
            }
        }
        .frame(width: Self.size * CharmSprite.room, height: Self.size * CharmSprite.room)
        .accessibilityHidden(true)
    }
}
