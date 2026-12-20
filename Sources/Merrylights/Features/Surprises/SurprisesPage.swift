import MerryCore
import SwiftUI

struct SurprisesPage: View {
    @Environment(SurpriseStore.self) private var surprises

    var body: some View {
        @Bindable var surprises = surprises
        Form {
            Section {
                PageHeader(title: "Surprises", detail: "They happen on their own now and then. Spoilers below.")
                Picker("How often", selection: $surprises.pace) {
                    ForEach(SurprisePace.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                Button("Surprise me", systemImage: "gift.fill") { surprises.play(now: .now) }
                    .buttonStyle(.borderedProminent).tint(Paint.cranberry)
            }
            ForEach(SurpriseTradition.allCases, id: \.self) { tradition in
                Section(tradition.name) {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 230), spacing: Spacing.small)], spacing: Spacing.small
                    ) {
                        ForEach(Surprise.allCases.filter { $0.tradition == tradition }, id: \.self) { surprise in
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
        }
        .formStyle(.grouped)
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
