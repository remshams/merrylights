import MerryCore
import SwiftUI

struct SurprisesView: View {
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
            Section("Ask for one") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: Spacing.small)], spacing: Spacing.small)
                {
                    ForEach(Surprise.allCases, id: \.self) { surprise in
                        ChoiceCard(
                            title: surprise.name, detail: surprise.blurb,
                            isSelected: surprises.performance?.surprise == surprise
                        ) {
                            surprises.play(surprise, now: .now)
                        } picture: {
                            CharmView(charm: .builtIn(surprise.emblem), size: 36)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

extension Surprise {
    fileprivate var emblem: CharmKind {
        switch self {
        case .sleigh: .santa
        case .burnedOutBulb: .elf
        case .cat: .bauble
        case .gingerbreadChase: .gingerbread
        case .train: .present
        case .snowballFight: .snowman
        case .reindeer: .reindeer
        case .northernLights: .snowflake
        case .shootingStar: .star
        }
    }
}
