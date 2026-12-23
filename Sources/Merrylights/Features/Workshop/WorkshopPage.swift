import MerryCore
import SwiftUI
import UniformTypeIdentifiers

/// The bulb factory: a small screen with a box on every edge and corner, and the charms to fill them with.
struct WorkshopPage: View {
    @Environment(GarlandStore.self) private var garland
    @State private var selection = Garland.Spot.side(.top)
    @State private var isImporting = false
    @State private var problem: String?

    var body: some View {
        VStack(spacing: Spacing.large) {
            PageHeader(
                title: "Workshop",
                detail:
                    "This is your \(garland.occasion.name) garland. Drag charms into the boxes around the little screen. Each side repeats its pattern. Drag one back to take it down."
            )
            VStack(spacing: Spacing.small) {
                ForEach(Occasion.allCases, id: \.self) { PresetBar(occasion: $0) }
            }
            factory
        }
        .padding(Spacing.xLarge)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.image], allowsMultipleSelection: true) {
            result in
            switch result {
            case .success(let urls): add(urls)
            case .failure(let error): problem = error.localizedDescription
            }
        }
        .alert(
            "That picture can't hang on the string",
            isPresented: .init(get: { problem != nil }, set: { if !$0 { problem = nil } })
        ) {
        } message: {
            Text(problem ?? "")
        }
    }

    private var factory: some View {
        VStack(spacing: Spacing.small) {
            HStack(spacing: Spacing.small) {
                SpotBox(spot: .corner(.topLeft), selection: $selection)
                SpotBox(spot: .side(.top), selection: $selection)
                SpotBox(spot: .corner(.topRight), selection: $selection)
            }
            HStack(spacing: Spacing.small) {
                SpotBox(spot: .side(.left), selection: $selection)
                CharmList(selection: selection, importPictures: { isImporting = true }, addPictures: add)
                    .frame(maxWidth: .infinity)
                SpotBox(spot: .side(.right), selection: $selection)
            }
            HStack(spacing: Spacing.small) {
                SpotBox(spot: .corner(.bottomLeft), selection: $selection)
                SpotBox(spot: .side(.bottom), selection: $selection)
                SpotBox(spot: .corner(.bottomRight), selection: $selection)
            }
        }
        .padding(Spacing.medium)
        .background {
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x1B2A55), Color(hex: 0x56608F)], startPoint: .top, endPoint: .bottom))
        }
        .environment(\.colorScheme, .dark)
    }

    private func add(_ urls: [URL]) {
        for url in urls {
            do { try garland.addPicture(from: url) } catch { problem = error.localizedDescription }
        }
    }
}

/// What a drag carries: a charm from the list, or one that already hangs somewhere.
enum WorkshopDrag {
    case charm(Charm)
    case hung(Charm, spot: Garland.Spot, index: Int)

    var text: String {
        switch self {
        case .charm(let charm): charm.token
        case .hung(let charm, .side(let side), let index): "\(charm.token)|\(side.rawValue)|\(index)"
        case .hung(let charm, .corner(let corner), let index): "\(charm.token)|\(corner.rawValue)|\(index)"
        }
    }

    init?(text: String) {
        let parts = text.split(separator: "|").map(String.init)
        guard let token = parts.first, let charm = Charm(token: token) else { return nil }
        guard parts.count == 3, let index = Int(parts[2]) else {
            guard parts.count == 1 else { return nil }
            self = .charm(charm)
            return
        }
        if let side = Garland.Side(rawValue: parts[1]) {
            self = .hung(charm, spot: .side(side), index: index)
        } else if let corner = Garland.Corner(rawValue: parts[1]) {
            self = .hung(charm, spot: .corner(corner), index: index)
        } else {
            return nil
        }
    }
}

/// The ready-made garlands made for one occasion. All of them can hang on every day.
private struct PresetBar: View {
    @Environment(GarlandStore.self) private var garland
    let occasion: Occasion

    var body: some View {
        HStack(spacing: Spacing.small) {
            Text(occasion.name).font(TextRole.caption).foregroundStyle(.secondary)
                .frame(width: 50, alignment: .leading)
            ForEach(GarlandPreset.allCases.filter { $0.occasion == occasion }, id: \.self) { preset in
                let isSelected = garland.preset == preset
                Button {
                    withAnimation { garland.apply(preset) }
                } label: {
                    VStack(spacing: 0) {
                        HStack(spacing: -Spacing.small) {
                            ForEach(Array(samples(preset).enumerated()), id: \.offset) { index, charm in
                                CharmView(charm: charm, variant: index, size: 22)
                            }
                        }
                        Text(preset.name).font(TextRole.caption).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .padding(.vertical, Spacing.xSmall)
                    .frame(minWidth: 0, maxWidth: .infinity)
                    .background(
                        isSelected
                            ? Paint.cranberry.opacity(Emphasis.selectedFill) : .primary.opacity(Emphasis.restingFill),
                        in: .rect(cornerRadius: CornerRadius.small)
                    )
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Hang the \(preset.name) garland")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private func samples(_ preset: GarlandPreset) -> [Charm] {
        let garland = preset.garland
        var seen: [Charm] = []
        for charm in Garland.Side.allCases.flatMap(garland.pattern(on:)) where !seen.contains(charm) {
            seen.append(charm)
        }
        return Array(seen.prefix(4))
    }
}

struct SpotBox: View {
    @Environment(GarlandStore.self) private var garland
    let spot: Garland.Spot
    @Binding var selection: Garland.Spot
    @State private var isTargeted = false
    @State private var size = CGSize.zero

    var body: some View {
        let charms = garland.garland.charms(at: spot)
        let isSelected = selection == spot
        ZStack {
            RoundedRectangle(cornerRadius: CornerRadius.small)
                .fill(.white.opacity(isTargeted ? 0.3 : 0.1))
            RoundedRectangle(cornerRadius: CornerRadius.small)
                .strokeBorder(
                    isSelected || isTargeted ? Paint.gold : .white.opacity(Emphasis.border),
                    lineWidth: isSelected ? 2 : 1)
            if charms.isEmpty {
                Image(systemName: "plus").foregroundStyle(.secondary)
            } else {
                stack {
                    ForEach(Array(charms.enumerated()), id: \.offset) { index, charm in
                        HungCharmButton(charm: charm, spot: spot, index: index)
                    }
                }
            }
        }
        .frame(width: width, height: height)
        .frame(maxWidth: width == nil ? .infinity : nil, maxHeight: height == nil ? .infinity : nil)
        .onGeometryChange(for: CGSize.self) {
            $0.size
        } action: {
            size = $0
        }
        .contentShape(.rect)
        .onTapGesture { selection = spot }
        .dropDestination(for: String.self) { texts, location in
            texts.compactMap(WorkshopDrag.init(text:)).map { drop($0, at: location) }.contains(true)
        } isTargeted: {
            isTargeted = $0
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(spot.title), \(charms.count) charms")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction { selection = spot }
    }

    private var isHorizontal: Bool { if case .side(let side) = spot { side.isHorizontal } else { false } }
    private var isSide: Bool { if case .side = spot { true } else { false } }
    private var width: CGFloat? { isHorizontal ? nil : 66 }
    private var height: CGFloat? { isSide && !isHorizontal ? nil : 66 }

    @ViewBuilder
    private func stack(@ViewBuilder content: () -> some View) -> some View {
        if isHorizontal {
            HStack(spacing: Spacing.xSmall) { content() }
        } else {
            VStack(spacing: Spacing.xSmall) { content() }
        }
    }

    private func drop(_ drag: WorkshopDrag, at location: CGPoint) -> Bool {
        let position = position(at: location)
        return withAnimation {
            switch drag {
            case .charm(let charm):
                garland.garland.hang(charm, at: spot, position: position)
            case .hung(let charm, let origin, let index):
                garland.garland.move(charm, from: origin, index: index, to: spot, position: position)
            }
        }
    }

    private func position(at location: CGPoint) -> Int {
        Self.gap(
            at: location, in: size, isHorizontal: isHorizontal, count: garland.garland.charms(at: spot).count)
    }

    /// The gap between two of `count` charms in a box of `size` that is nearest to `location`. The charms sit in the
    /// middle of the box, so the gap can lie past either end.
    static func gap(at location: CGPoint, in size: CGSize, isHorizontal: Bool, count: Int) -> Int {
        let along = isHorizontal ? location.x - size.width / 2 : location.y - size.height / 2
        return Int((along / pitch + CGFloat(count) / 2).rounded())
    }

    /// The distance from one hung charm to the next.
    static let pitch = HungCharmButton.size * CharmSprite.room + Spacing.xSmall
}

private struct HungCharmButton: View {
    static let size: CGFloat = 38

    @Environment(GarlandStore.self) private var garland
    let charm: Charm
    let spot: Garland.Spot
    let index: Int
    @State private var isHovered = false

    var body: some View {
        CharmView(charm: charm, variant: index, size: Self.size)
            .overlay(alignment: .topTrailing) {
                if isHovered {
                    Button {
                        withAnimation { _ = garland.garland.takeDown(charm, at: spot, index: index) }
                    } label: {
                        Image(systemName: "xmark.circle.fill").symbolRenderingMode(.palette)
                            .foregroundStyle(.white, Paint.cranberry)
                    }
                    .buttonStyle(.plain)
                }
            }
            .onHover { isHovered = $0 }
            .draggable(WorkshopDrag.hung(charm, spot: spot, index: index).text)
            .help(garland.name(of: charm))
            .accessibilityElement()
            .accessibilityLabel(garland.name(of: charm))
            .accessibilityAction(named: "Take down") { garland.garland.takeDown(charm, at: spot, index: index) }
    }
}

private struct CharmList: View {
    @Environment(GarlandStore.self) private var garland
    let selection: Garland.Spot
    let importPictures: () -> Void
    let addPictures: ([URL]) -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: Spacing.small)], spacing: Spacing.small) {
                ForEach(garland.customCharms) { custom in
                    CharmRow(charm: custom.charm, name: custom.name, blurb: "Your own picture.", selection: selection)
                        .contextMenu {
                            Button("Delete Picture", role: .destructive) { garland.removePicture(custom) }
                        }
                }
                ForEach(CharmKind.listed(during: garland.occasion), id: \.self) { kind in
                    CharmRow(charm: .builtIn(kind), name: kind.name, blurb: kind.blurb, selection: selection)
                }
                Button(action: importPictures) {
                    Label("Add your own picture…", systemImage: "photo.badge.plus")
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.bordered)
            }
            .padding(Spacing.small)
        }
        .background(.black.opacity(Emphasis.border), in: .rect(cornerRadius: CornerRadius.medium))
        .dropDestination(for: String.self) { texts, _ in
            guard case .hung(let charm, let spot, let index)? = texts.first.flatMap(WorkshopDrag.init(text:)) else {
                return false
            }
            return withAnimation { garland.garland.takeDown(charm, at: spot, index: index) }
        }
        .dropDestination(for: URL.self) { urls, _ in
            addPictures(urls)
            return !urls.isEmpty
        }
    }
}

private struct CharmRow: View {
    @Environment(GarlandStore.self) private var garland
    let charm: Charm
    let name: String
    let blurb: String
    let selection: Garland.Spot
    @State private var isHovered = false

    var body: some View {
        let hasRoom = garland.garland.hasRoom(at: selection)
        Button {
            withAnimation { _ = garland.garland.hang(charm, at: selection) }
        } label: {
            HStack(spacing: Spacing.small) {
                CharmView(charm: charm, isLit: isHovered, size: 38)
                VStack(alignment: .leading, spacing: 0) {
                    Text(name).font(TextRole.heading)
                    Text(blurb).font(TextRole.caption).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.xSmall)
            .background(.white.opacity(isHovered ? 0.14 : 0.04), in: .rect(cornerRadius: CornerRadius.small))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .draggable(WorkshopDrag.charm(charm).text) { CharmView(charm: charm, size: 44) }
        .help(hasRoom ? "Click to hang it on \(selection.title.lowercased())" : "\(selection.title) is full")
        .accessibilityHint(hasRoom ? "Hangs it on \(selection.title.lowercased())" : "\(selection.title) is full")
    }
}

extension Garland.Spot {
    fileprivate var title: String {
        switch self {
        case .side(.top): "The top"
        case .side(.bottom): "The bottom"
        case .side(.left): "The left side"
        case .side(.right): "The right side"
        case .corner(.topLeft): "The top left corner"
        case .corner(.topRight): "The top right corner"
        case .corner(.bottomLeft): "The bottom left corner"
        case .corner(.bottomRight): "The bottom right corner"
        }
    }
}

extension GarlandStore {
    fileprivate func name(of charm: Charm) -> String {
        switch charm {
        case .builtIn(let kind): kind.name
        case .custom: customCharms.first { $0.charm == charm }?.name ?? "Your picture"
        }
    }
}
