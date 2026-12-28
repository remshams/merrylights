#if DEBUG
    import AppKit
    import MerryCore
    import SwiftUI

    /// Renders the decorations and the windows to PNG files, for review without a screen.
    ///
    /// `Merrylights --snapshots <folder>` writes the pictures and quits. `--film <surprise> <folder>` writes the
    /// frames of one surprise, and `--icon <file>` the app icon. `--film cat@5 <folder>` stops the surprise after 5
    /// seconds.
    enum Snapshots {
        private static let screen = CGSize(width: 1600, height: 900)
        private static let start = Date(timeIntervalSinceReferenceDate: 829_000_000)

        /// New Year's surprises play shortly before New Year, so the year in them is the one of the other pictures.
        private static func start(of surprise: Surprise?) -> Date {
            surprise?.category == .newYear ? evening(30) : start
        }

        static func renderIfAsked() -> Bool {
            let arguments = CommandLine.arguments
            if let index = arguments.firstIndex(of: "--snapshots"), arguments.count > index + 1 {
                Task {
                    await renderAll(to: URL(filePath: arguments[index + 1], directoryHint: .isDirectory))
                    exit(0)
                }
                return true
            }
            if let index = arguments.firstIndex(of: "--film"), arguments.count > index + 2 {
                film(arguments[index + 1], to: URL(filePath: arguments[index + 2], directoryHint: .isDirectory))
                exit(0)
            }
            if let index = arguments.firstIndex(of: "--icon"), arguments.count > index + 1 {
                let file = URL(filePath: arguments[index + 1])
                write(
                    AppIcon.render(), file.deletingLastPathComponent(), file.deletingPathExtension().lastPathComponent)
                exit(0)
            }
            return false
        }

        /// No windows, and the pointer rests on no screen.
        static let idleDesktop = DesktopReader(
            pointer: { CGPoint(x: -100_000, y: -100_000) }, isButtonPressed: { false }, windows: { [] },
            reducesMotion: { false })

        /// The app as it ships, without the user's settings and files. It celebrates Christmas on every day, so
        /// pictures and tests have the advent calendar. The countdown and the doors still go by today's date.
        static func makeRuntime(audio: any SystemAudio = NoAudio(), desktop: DesktopReader = idleDesktop)
            -> HolidayRuntime
        {
            let preferences = InMemoryPreferences()
            // Before the runtime starts, so no garland takes over in the first frame.
            OccasionStore(preferences: preferences).choice = .christmas
            return HolidayRuntime(
                preferences: preferences, pictures: NoPictures(), picture: { _ in nil }, songs: NoSongs(),
                player: SilentPlayer(), audio: audio, desktop: desktop)
        }

        // MARK: Windows

        private static func renderAll(to folder: URL) async {
            let runtime = makeRuntime()
            runtime.jukebox.play(.carol(.deckTheHalls))
            let sixteenth =
                Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 12)) ?? .now
            for door in [1, 2, 3, 4, 7, 8, 12] { runtime.advent.open(door, on: sixteenth) }
            for page in MainPage.allCases {
                await self.page(page, runtime, folder, "page-\(page.rawValue)")
            }
            await panel(runtime, folder, "menu-panel")
            runtime.occasions.choice = .newYear
            for page in [MainPage.workshop, .music, .surprises, .nightShow, .settings] {
                await self.page(page, runtime, folder, "new-year-page-\(page.rawValue)")
            }
            await panel(runtime, folder, "new-year-menu-panel")
            runtime.occasions.choice = .christmas

            still("overlay", nil, at: 160, runtime, folder)
            stills(of: Surprise.allCases.filter { $0.category != .newYear }, runtime, folder)
            for surprise in [Surprise.sleigh, .gingerbreadChase, .candleArch] {
                guard let (name, time) = surprise.show.stills.first else { continue }
                still("\(name)-stopped", surprise, at: time, isStopped: true, runtime, folder)
            }
            for preset in GarlandPreset.allCases {
                runtime.garland.apply(preset)
                still("garland-\(preset.rawValue)", nil, at: 30, runtime, folder)
            }
            runtime.garland.apply(.classic)
            runtime.garland.isRetro = true
            still("garland-1995-pixels", nil, at: 30, runtime, folder)
            runtime.garland.isRetro = false
            nightShow(runtime, folder, "night-show", on: evening(16))
            runtime.occasions.choice = .newYear
            nightShow(runtime, folder, "new-year-night-show", on: evening(28))
            runtime.occasions.choice = .christmas
            runtime.snow.isCalm = true
            still("overlay-calm-snow", nil, at: 160, runtime, folder)
            write(charms(runtime.sprites), folder, "charms")
            // Last, because the order changes a few pixels of the pictures that follow.
            runtime.snow.isCalm = false
            runtime.garland.apply(.midnight)
            stills(of: Surprise.allCases.filter { $0.category == .newYear }, runtime, folder)
            runtime.occasions.choice = .automatic
            // Between two small shows and in the big one.
            nightShow(runtime, folder, "new-years-eve", on: evening(31))
            nightShow(runtime, folder, "midnight", on: midnight)
        }

        private static func page(_ page: MainPage, _ runtime: HolidayRuntime, _ folder: URL, _ name: String) async {
            runtime.mainWindow.page = page
            // These pages are long, and their last cards and songs matter as much as their first.
            let height: CGFloat =
                switch page {
                case .surprises: 1750
                case .music: 4050
                default: 760
                }
            await window(MainWindowView().holiday(runtime), CGSize(width: 980, height: height), folder, name)
        }

        private static func panel(_ runtime: HolidayRuntime, _ folder: URL, _ name: String) async {
            await window(
                MenuBarPanel(open: { _ in }).holiday(runtime), CGSize(width: 320, height: 420), folder, name)
        }

        private static func window(_ view: some View, _ size: CGSize, _ folder: URL, _ name: String) async {
            let window = NSWindow(
                contentRect: CGRect(origin: CGPoint(x: -4000, y: 0), size: size),
                styleMask: [.titled, .fullSizeContentView],
                backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
            window.contentView = host
            window.orderFrontRegardless()
            try? await Task.sleep(for: .seconds(1.5))
            if let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: bitmap)
                write(bitmap, folder, name)
            }
            window.close()
        }

        // MARK: Decorations

        /// Every charm off and on, as it hangs in the garland, as 1995 pixels, and large.
        private static func charms(_ sprites: CharmSprites) -> CGImage? {
            let columns: [(size: CGFloat, isRetro: Bool)] = [(46, false), (46, true), (160, false)]
            func row(_ kind: CharmKind) -> some View {
                HStack(spacing: Spacing.small) {
                    Text(kind.name).frame(width: 110, alignment: .leading)
                    ForEach(columns.indices, id: \.self) { column in
                        ForEach([false, true], id: \.self) { isLit in
                            let (size, isRetro) = columns[column]
                            if let image = sprites.image(
                                for: .builtIn(kind), variant: 0, isLit: isLit, size: size, isRetro: isRetro)
                            {
                                Image(decorative: image, scale: 1).resizable()
                                    .interpolation(isRetro ? .none : .high)
                                    .frame(width: size * CharmSprite.room, height: size * CharmSprite.room)
                            }
                        }
                    }
                }
            }
            let kinds = CharmKind.allCases
            let perColumn = 10
            return HStack(alignment: .top, spacing: Spacing.small) {
                ForEach(Array(stride(from: 0, to: kinds.count, by: perColumn)), id: \.self) { first in
                    VStack(spacing: 0) {
                        ForEach(kinds[first..<min(first + perColumn, kinds.count)], id: \.self) { row($0) }
                    }
                }
            }
            .foregroundStyle(.white).background(Color(hex: 0x1C2E5C)).cgImage(scale: 1)
        }

        private static func stills(of surprises: [Surprise], _ runtime: HolidayRuntime, _ folder: URL) {
            for surprise in surprises {
                for (name, time) in surprise.show.stills { still(name, surprise, at: time, runtime, folder) }
            }
        }

        private static let windows = [
            DesktopWindow(id: 1, frame: CGRect(x: 860, y: 300, width: 520, height: 360)),
            DesktopWindow(id: 2, frame: CGRect(x: 230, y: 190, width: 760, height: 470)),
        ]

        private static func decorations(_ runtime: HolidayRuntime, _ performance: Performance?) -> Decorations {
            Decorations(
                look: GarlandLook(
                    garland: runtime.garland.garland, size: 46, isRetro: runtime.garland.isRetro,
                    twinkle: Twinkle(pattern: .twinkle), wind: 0.4),
                showsGarland: true, weather: Weather(amount: 0.45, wind: 20, isCalm: runtime.snow.isCalm),
                squallCount: 0, performance: performance)
        }

        private static func still(
            _ name: String, _ surprise: Surprise?, at time: Double, isStopped: Bool = false, _ runtime: HolidayRuntime,
            _ folder: URL
        ) {
            let scene = ScreenScene(sprites: runtime.sprites)
            let start = start(of: surprise)
            var end = start.addingTimeInterval(time)
            // Snow needs a few minutes to pile up before the picture is taken.
            run(scene, runtime, nil, from: start.addingTimeInterval(-140), to: start)
            var performance = surprise.map { Performance(surprise: $0, start: start) }
            run(scene, runtime, performance, from: start, to: end)
            if isStopped {
                // A moment later, the figures are crumbling.
                let stop = end
                performance?.stop(at: stop)
                end += 0.25
                run(scene, runtime, performance, from: stop, to: end)
            }
            write(frame(scene, decorations(runtime, performance), at: end, scale: 1.5), folder, name)
        }

        private static func run(
            _ scene: ScreenScene, _ runtime: HolidayRuntime, _ performance: Performance?, from: Date, to end: Date
        ) {
            let decorations = decorations(runtime, performance)
            var date = from
            while date < end {
                scene.advance(decorations, size: screen, to: date)
                scene.setLedges(SnowLedge.ledges(of: windows, in: screen))
                date += 1.0 / 30
            }
        }

        private static func frame(_ scene: ScreenScene, _ decorations: Decorations, at date: Date, scale: CGFloat)
            -> CGImage?
        {
            let view = Canvas { context, size in
                drawDesktop(size, in: context)
                let sprites = scene.sprites(decorations, size: size, date: date)
                if let image = SpriteRenderer.shared?.image(of: sprites, size: size, scale: scale) {
                    context.draw(Image(decorative: image, scale: scale), in: CGRect(origin: .zero, size: size))
                }
                // A layer of its own, like the surprise's view in the overlay's window.
                context.drawLayer { scene.drawSurprise(decorations, in: $0, size: size, date: date) }
            }
            return view.cgImage(size: screen, scale: scale)
        }

        /// A stand-in desktop with two windows.
        private static func drawDesktop(_ size: CGSize, in context: GraphicsContext) {
            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .linearGradient(
                    Gradient(colors: [Color(hex: 0x1C2E5C), Color(hex: 0x4A5C96), Color(hex: 0x8A86B8)]),
                    startPoint: .zero, endPoint: CGPoint(x: size.width * 0.4, y: size.height)))
            for window in windows.reversed() {
                let frame = window.frame
                context.fill(
                    Path(roundedRect: frame, cornerRadius: SnowLedge.windowCorner),
                    with: .color(Color(hex: 0xF6F7FA)))
                for (index, color) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
                    context.fill(
                        .circle(frame.minX + 20 + CGFloat(index) * 20, frame.minY + 20, 6),
                        with: .color(Color(hex: UInt32(color))))
                }
                for line in 0..<Int((frame.height - 80) / 26) {
                    let width = (frame.width - 80) * (0.4 + 0.6 * scatter(line, window.id))
                    context.fill(
                        .box(frame.minX + 30, frame.minY + 56 + CGFloat(line) * 26, width, 9, round: 4),
                        with: .color(Color(hex: 0xD5DAE4)))
                }
            }
        }

        /// Shortly after eight on a day in December. The pictures of the night show need a date, because rockets go by the
        /// clock. On New Year's Eve, a rocket bursts in the picture of a show that starts at this second.
        private static func evening(_ day: Int) -> Date {
            let parts = DateComponents(year: 2026, month: 12, day: day, hour: 20, minute: 8, second: 3)
            return Calendar.current.date(from: parts) ?? .now
        }

        /// The big show starts, and both hands of the church clock still point to twelve in the pictures.
        private static var midnight: Date {
            Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 1, second: 3)) ?? .now
        }

        /// Two pictures of a show that starts at `start`.
        private static func nightShow(_ runtime: HolidayRuntime, _ folder: URL, _ name: String, on start: Date) {
            let scene = NightShowScene(sprites: runtime.sprites)
            let look = decorations(runtime, nil).look
            func picture(at time: Double) -> CGImage? {
                let date = start.addingTimeInterval(time)
                let sprites = scene.sprites(
                    size: screen, time: time, village: runtime.nightShow.village(on: date),
                    churchClock: ChurchClock(at: date),
                    rockets: runtime.nightShow.rockets(at: date),
                    greeting: runtime.nightShow[greetingOn: date], look: look)
                return SpriteRenderer.shared?.image(of: sprites, size: screen, scale: 1)
            }
            for step in stride(from: 0.0, through: 24.5, by: 0.1) {
                scene.advance(
                    size: screen, to: step, date: start.addingTimeInterval(step), look: look,
                    isSnowCalm: runtime.snow.isCalm)
                if abs(step - 2.2) < 0.01 { write(picture(at: step), folder, "\(name)-writes") }
            }
            write(picture(at: 24.5), folder, name)
        }

        private static func film(_ request: String, to folder: URL) {
            let parts = request.split(separator: "@")
            guard let name = parts.first, let surprise = Surprise(rawValue: String(name)) else { return }
            let stop = parts.count > 1 ? Double(parts[1]) : nil
            let runtime = makeRuntime()
            let scene = ScreenScene(sprites: runtime.sprites)
            let start = start(of: surprise)
            run(scene, runtime, nil, from: start.addingTimeInterval(-90), to: start)
            var decorations = decorations(runtime, Performance(surprise: surprise, start: start))
            for number in 0..<Int((stop.map { $0 + Performance.farewell } ?? surprise.duration) * 30) {
                let time = Double(number) / 30
                let date = start.addingTimeInterval(time)
                if let stop, time >= stop { decorations.performance?.stop(at: date) }
                scene.advance(decorations, size: screen, to: date)
                write(frame(scene, decorations, at: date, scale: 0.8), folder, String(format: "%04d", number))
            }
        }

        // MARK: Files

        private static func write(_ image: CGImage?, _ folder: URL, _ name: String) {
            if let image { write(NSBitmapImageRep(cgImage: image), folder, name) }
        }

        private static func write(_ bitmap: NSBitmapImageRep, _ folder: URL, _ name: String) {
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try bitmap.representation(using: .png, properties: [:])?.write(
                    to: folder.appending(path: "\(name).png"))
            } catch {
                print("Can't write \(name): \(error)")
            }
        }
    }

    private final class NoPictures: CharmPictures {
        func add(from source: URL, id: UUID) throws {}
        func remove(_ id: UUID) {}
    }

    private final class NoSongs: SongFiles {
        func names() -> [String] { [] }
        func data(named name: String) throws -> Data { Data() }
        func add(_ source: URL) throws -> String { source.lastPathComponent }
        func remove(_ name: String) {}
    }

    private final class NoAudio: SystemAudio {
        let permissionHolder = "snapshots"
        func start(
            onAnswer: @escaping @MainActor () -> Void, onTones: @escaping @MainActor (Set<Int>, Double) -> Void,
            onFailure: @escaping @MainActor () -> Void
        ) {}
        func stop() {}
        func checkOtherApps(report: @escaping @MainActor (OtherApps) -> Void) {}
    }

    private final class SilentPlayer: SongPlayer {
        var volume = 0.0
        var position: Double?
        var place = 0.0
        func play(
            _ score: Score, with instrument: Instrument, from seconds: Double,
            onSoundChange: @escaping @MainActor (Bool) -> Void, onEnd: @escaping @MainActor () -> Void
        ) {}
        func pause() {}
        func stop() {}
    }
#endif
