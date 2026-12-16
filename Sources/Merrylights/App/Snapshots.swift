#if DEBUG
    import AppKit
    import MerryCore
    import SwiftUI

    /// Renders the decorations and the windows to PNG files, for review without a screen.
    ///
    /// `Merrylights --snapshots <folder>` writes the pictures and quits. `--film <surprise> <folder>` writes the
    /// frames of one surprise, and `--icon <file>` the app icon.
    enum Snapshots {
        private static let screen = CGSize(width: 1600, height: 900)
        private static let start = Date(timeIntervalSinceReferenceDate: 829_000_000)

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

        /// The app as it ships, without the user's settings and files.
        static func makeRuntime() -> HolidayRuntime {
            HolidayRuntime(
                preferences: InMemoryPreferences(), pictures: NoPictures(), picture: { _ in nil }, songs: NoSongs(),
                player: SilentPlayer())
        }

        // MARK: Windows

        private static func renderAll(to folder: URL) async {
            let runtime = makeRuntime()
            runtime.jukebox.play(.carol(.deckTheHalls))
            let sixteenth =
                Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 12)) ?? .now
            for door in [1, 2, 3, 4, 7, 8, 12] { runtime.advent.open(door, on: sixteenth) }
            for page in MainPage.allCases {
                runtime.mainWindow.page = page
                await window(
                    MainWindowView().holiday(runtime), CGSize(width: 980, height: 760), folder, "page-\(page.rawValue)")
            }
            await window(
                MenuBarPanel(open: { _ in }).holiday(runtime), CGSize(width: 320, height: 420), folder, "menu-panel")

            for (name, surprise, time) in stills { still(name, surprise, at: time, runtime, folder) }
            for preset in GarlandPreset.allCases {
                runtime.garland.apply(preset)
                still("garland-\(preset.rawValue)", nil, at: 30, runtime, folder)
            }
            runtime.garland.apply(.classic)
            runtime.garland.isRetro = true
            still("garland-1995-pixels", nil, at: 30, runtime, folder)
            runtime.garland.isRetro = false
            nightShow(runtime, folder)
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

        private static let stills: [(String, Surprise?, Double)] = [
            ("overlay", nil, 160), ("sleigh", .sleigh, 8.2), ("burned-out-bulb", .burnedOutBulb, 8.3),
            ("cat-sits", .cat, 3.7), ("cat-jumps", .cat, 5.5), ("gingerbread", .gingerbreadChase, 3),
            ("gingerbread-returns", .gingerbreadChase, 8.6), ("train", .train, 11.5),
            ("snowballs", .snowballFight, 4.2),
            ("snowball-hits-you", .snowballFight, 10.6), ("reindeer", .reindeer, 5.75),
            ("northern-lights", .northernLights, 9), ("shooting-stars", .shootingStar, 6.4),
        ]

        private static let windows = [
            DesktopWindow(id: 1, frame: CGRect(x: 860, y: 300, width: 520, height: 360)),
            DesktopWindow(id: 2, frame: CGRect(x: 230, y: 190, width: 760, height: 470)),
        ]

        private static func decorations(_ runtime: HolidayRuntime, _ performance: Performance?) -> Decorations {
            Decorations(
                look: GarlandLook(
                    garland: runtime.garland.garland, size: 46, isRetro: runtime.garland.isRetro,
                    twinkle: Twinkle(pattern: .twinkle), wind: 0.4),
                showsGarland: true, weather: Weather(amount: 0.45, wind: 20), squallCount: 0, performance: performance)
        }

        private static func still(
            _ name: String, _ surprise: Surprise?, at time: Double, _ runtime: HolidayRuntime, _ folder: URL
        ) {
            let scene = ScreenScene(sprites: runtime.sprites)
            let end = start.addingTimeInterval(time)
            // Snow needs a few minutes to pile up before the picture is taken.
            run(scene, runtime, nil, from: start.addingTimeInterval(-140), to: start)
            let performance = surprise.map { Performance(surprise: $0, start: start) }
            run(scene, runtime, performance, from: start, to: end)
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
                draw(scene.sprites(decorations, size: size, date: date), in: context, size: size, scale: scale)
                // A layer of its own, like the surprise's view in the overlay's window.
                context.drawLayer { scene.drawSurprise(decorations, in: $0, size: size, date: date) }
            }
            let renderer = ImageRenderer(content: view.frame(width: screen.width, height: screen.height))
            renderer.scale = scale
            return renderer.cgImage
        }

        private static func draw(_ sprites: [SpriteBatch], in context: GraphicsContext, size: CGSize, scale: CGFloat) {
            guard let image = SpriteRenderer.shared?.image(of: sprites, size: size, scale: scale) else { return }
            context.draw(Image(decorative: image, scale: scale), in: CGRect(origin: .zero, size: size))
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
                context.fill(Path(roundedRect: frame, cornerRadius: 12), with: .color(Color(hex: 0xF6F7FA)))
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

        private static func nightShow(_ runtime: HolidayRuntime, _ folder: URL) {
            let scene = NightShowScene(sprites: runtime.sprites)
            let look = decorations(runtime, nil).look
            func picture(at time: Double) -> CGImage? {
                let canvas = Canvas { context, size in
                    let sprites = scene.sprites(
                        size: size, time: time, greeting: runtime.nightShow.greeting, look: look)
                    draw(sprites, in: context, size: size, scale: 1)
                }
                return ImageRenderer(content: canvas.frame(width: screen.width, height: screen.height)).cgImage
            }
            for step in stride(from: 0.0, through: 24.5, by: 0.1) {
                scene.advance(size: screen, to: step, look: look)
                if abs(step - 2.2) < 0.01 { write(picture(at: step), folder, "night-show-writes") }
            }
            write(picture(at: 24.5), folder, "night-show")
        }

        private static func film(_ name: String, to folder: URL) {
            guard let surprise = Surprise(rawValue: name) else { return }
            let runtime = makeRuntime()
            let scene = ScreenScene(sprites: runtime.sprites)
            run(scene, runtime, nil, from: start.addingTimeInterval(-90), to: start)
            let performance = Performance(surprise: surprise, start: start)
            let decorations = decorations(runtime, performance)
            for number in 0..<Int(surprise.duration * 30) {
                let date = start.addingTimeInterval(Double(number) / 30)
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

    // Snapshots show the app as it ships, without the user's own files.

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

    private final class SilentPlayer: SongPlayer {
        var volume = 0.0
        var position: Double?
        func play(_ score: Score, with instrument: Instrument, onEnd: @escaping @MainActor () -> Void) {}
        func stop() {}
    }
#endif
