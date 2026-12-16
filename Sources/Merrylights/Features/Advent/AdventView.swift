import MerryCore
import SwiftUI

/// 24 doors in front of the village.
struct AdventView: View {
    @Environment(AdventStore.self) private var advent
    @Environment(SurpriseStore.self) private var surprises
    @Environment(JukeboxStore.self) private var jukebox
    @Environment(GarlandStore.self) private var garland
    /// The day the page shows. Snapshots fix it.
    var today: Date?
    @State private var shown: Int?
    @State private var shaken: Int?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            page(on: today ?? timeline.date)
        }
    }

    private func page(on date: Date) -> some View {
        ZStack {
            VillagePicture().ignoresSafeArea()
            VStack(spacing: Spacing.medium) {
                Text(advent.countdown(on: date).headline)
                    .font(TextRole.display).foregroundStyle(Paint.warm).shadow(color: .black, radius: 6, y: 2)
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.medium), count: 6),
                    spacing: Spacing.medium
                ) {
                    ForEach(AdventCalendar.arrangement, id: \.self) { door in
                        AdventDoor(
                            number: door, isOpen: advent.isOpen(door, on: date),
                            isReady: advent.canOpen(door, on: date), isShaken: shaken == door
                        ) { knock(door, on: date) }
                    }
                }
                treatCard(on: date)
            }
            .padding(Spacing.xLarge)
        }
    }

    @ViewBuilder
    private func treatCard(on date: Date) -> some View {
        let card = HStack(spacing: Spacing.medium) {
            if let shown {
                let treat = AdventCalendar.treat(behind: shown)
                CharmView(charm: .builtIn(treat.picture), size: 48)
                Text(treat.text).font(TextRole.body).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Spacing.small)
                Button(treat.gift.actionName) { unwrap(treat.gift) }
            } else {
                CharmView(charm: .builtIn(.holly), size: 48)
                Text(hint(on: date)).font(TextRole.body)
                Spacer(minLength: 0)
            }
        }
        card
            .padding(.horizontal, Spacing.large).padding(.vertical, Spacing.small)
            .frame(maxWidth: .infinity, minHeight: 72)
            .background(.regularMaterial, in: .rect(cornerRadius: CornerRadius.medium))
            .environment(\.colorScheme, .dark)
    }

    private func hint(on date: Date) -> String {
        if let door = advent.waitingDoor(on: date) { return "Door \(door) is waiting for you." }
        return advent.canOpen(1, on: date)
            ? "Come back tomorrow for the next door." : "The first door opens on December 1."
    }

    private func knock(_ door: Int, on date: Date) {
        let wasOpen = advent.isOpen(door, on: date)
        guard let treat = withAnimation(.spring(duration: 0.8, bounce: 0.25), { advent.open(door, on: date) }) else {
            // Locked doors only rattle.
            withAnimation(.linear(duration: 0.35)) {
                shaken = door
            } completion: {
                shaken = nil
            }
            return
        }
        withAnimation { shown = door }
        // A new garland would replace the user's own, so it waits for the button.
        if !wasOpen, !treat.gift.replacesGarland { unwrap(treat.gift) }
    }

    private func unwrap(_ gift: AdventTreat.Gift) {
        switch gift {
        case .surprise(let surprise): surprises.play(surprise, now: .now)
        case .carol(let carol): jukebox.play(.carol(carol))
        case .garland(let preset): withAnimation { garland.apply(preset) }
        }
    }
}

extension AdventTreat.Gift {
    fileprivate var actionName: String {
        switch self {
        case .surprise: "Show me again"
        case .carol: "Play the carol"
        case .garland(let preset): "Hang up \(preset.name)"
        }
    }

    fileprivate var replacesGarland: Bool { if case .garland = self { true } else { false } }
}

private struct AdventDoor: View {
    let number: Int
    let isOpen: Bool
    let isReady: Bool
    let isShaken: Bool
    let action: () -> Void
    @State private var isHovered = false

    private static let colors = [Paint.cranberry, Paint.pine, Color(hex: 0x27539E), Paint.amber]

    var body: some View {
        Button(action: action) {
            ZStack {
                // What is behind the door.
                RoundedRectangle(cornerRadius: CornerRadius.small)
                    .fill(
                        RadialGradient(
                            colors: [Paint.warm, Paint.amber, Paint.crust], center: .center, startRadius: 0,
                            endRadius: 70))
                CharmView(charm: .builtIn(AdventCalendar.treat(behind: number).picture), size: 44)
                    .scaleEffect(isOpen ? 1 : 0.3)
                door
                    .rotation3DEffect(
                        .degrees(isOpen ? -104 : (isHovered && isReady ? -22 : 0)), axis: (0, 1, 0), anchor: .leading,
                        perspective: 0.5
                    )
                    .opacity(isOpen ? 0.9 : 1)
            }
            .frame(maxWidth: .infinity, minHeight: 66, maxHeight: 92)
            .modifier(Rattle(progress: isShaken ? 1 : 0))
            .animation(.easeOut(duration: 0.2), value: isHovered)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel("Door \(number)")
        .accessibilityValue(isOpen ? "Open" : (isReady ? "Ready to open" : "Locked"))
    }

    private var door: some View {
        let color = Self.colors[number % Self.colors.count]
        return ZStack {
            RoundedRectangle(cornerRadius: CornerRadius.small)
                .fill(
                    LinearGradient(
                        colors: [color.lighter(0.12), color, color.darker(0.25)], startPoint: .topLeading,
                        endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: CornerRadius.small).strokeBorder(
                Paint.gold.opacity(isReady ? 1 : 0.35), lineWidth: 2)
            Text("\(number)").font(TextRole.door).foregroundStyle(Paint.warm).shadow(
                color: .black.opacity(0.6), radius: 2, y: 1)
            HStack {
                Spacer()
                Circle().fill(Paint.gold).frame(width: 7, height: 7).padding(.trailing, Spacing.small)
            }
        }
        .brightness(isReady ? 0 : -0.16)
        .saturation(isReady ? 1 : 0.6)
    }
}

/// Moves a view quickly left and right.
private struct Rattle: GeometryEffect {
    var progress: CGFloat
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: sin(progress * .pi * 6) * 4, y: 0))
    }
}
