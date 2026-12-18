import MerryCore
import SwiftUI

@main
struct MerrylightsApp: App {
    static let mainWindow = "main"

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarPanel(open: { delegate.runtime.showWindow(on: $0) }).holiday(delegate.runtime)
        } label: {
            MenuBarIcon(runtime: delegate.runtime)
        }
        .menuBarExtraStyle(.window)

        Window("Merrylights", id: Self.mainWindow) {
            MainWindowView().holiday(delegate.runtime)
        }
        .defaultSize(width: 980, height: 760)
        .defaultLaunchBehavior(.suppressed)
    }
}

private struct MenuBarIcon: View {
    @Environment(\.openWindow) private var openWindow
    let runtime: HolidayRuntime

    var body: some View {
        Image(
            systemName: isFadeLocked ? "eye.slash.fill" : runtime.garland.isOn ? "lightbulb.led.fill" : "lightbulb.led"
        )
        .accessibilityLabel(isFadeLocked ? "Merrylights, garland faded" : "Merrylights")
        .onAppear { runtime.install(openWindow) }
    }

    /// A double tap of the fade shortcut keeps the garland faded. A crossed-out eye shows why it stays faint.
    private var isFadeLocked: Bool { runtime.garland.isOn && runtime.garland.fadeSwitch.isLocked }
}

extension View {
    /// Puts every store into the environment.
    func holiday(_ runtime: HolidayRuntime) -> some View {
        environment(runtime.garland).environment(runtime.twinkle).environment(runtime.snow)
            .environment(runtime.jukebox).environment(runtime.surprises).environment(runtime.advent)
            .environment(runtime.nightShow).environment(runtime.mainWindow)
            .environment(\.charmSprites, runtime.sprites)
    }
}
