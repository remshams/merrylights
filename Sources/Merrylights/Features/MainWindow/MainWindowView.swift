import MerryCore
import SwiftUI

/// The pages of the main window.
enum MainPage: String, CaseIterable, Identifiable {
    case workshop, lights, snow, music, surprises, advent, nightShow, settings

    var id: Self { self }

    var title: String {
        switch self {
        case .workshop: "Workshop"
        case .lights: "Lights"
        case .snow: "Snow"
        case .music: "Music box"
        case .surprises: "Surprises"
        case .advent: "Advent calendar"
        case .nightShow: "Night show"
        case .settings: "Settings"
        }
    }

    var emblem: CharmKind {
        switch self {
        case .workshop: .holly
        case .lights: .standardBulb
        case .snow: .snowflake
        case .music: .bell
        case .surprises: .present
        case .advent: .star
        case .nightShow: .lantern
        case .settings: .elf
        }
    }
}

/// Which page is open. The menu bar panel sets it before it opens the window.
@Observable
final class MainWindowState {
    var page: MainPage? = .workshop
}

struct MainWindowView: View {
    @Environment(MainWindowState.self) private var state

    var body: some View {
        @Bindable var state = state
        NavigationSplitView {
            List(MainPage.allCases, selection: $state.page) { page in
                HStack(spacing: Spacing.small) {
                    CharmView(charm: .builtIn(page.emblem), size: 22)
                    Text(page.title)
                    Spacer()
                    if page == .advent { WaitingDoorDot() }
                }
            }
            .navigationSplitViewColumnWidth(214)
            .safeAreaInset(edge: .bottom) { LoginToggle().padding(Spacing.large) }
        } detail: {
            // The split view grows the pane to the full height of a page's list, past the bottom of the window. An
            // empty view asks for no room, and the page on top of it gets what there is.
            Color.clear.overlay {
                VStack(spacing: 0) {
                    LightStrip().frame(height: 38)
                    MainPageView(page: state.page ?? .workshop)
                }
            }
        }
        .navigationTitle("Merrylights")
        .frame(minWidth: 900, minHeight: 680)
    }
}

/// A red dot while today's door is closed.
private struct WaitingDoorDot: View {
    @Environment(AdventStore.self) private var advent

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            if advent.waitingDoor(on: timeline.date) != nil {
                Circle().fill(Paint.cranberry).frame(width: 8, height: 8).accessibilityLabel("A door is waiting")
            }
        }
    }
}

struct MainPageView: View {
    let page: MainPage

    var body: some View {
        switch page {
        case .workshop: WorkshopView()
        case .lights: LightsView()
        case .snow: SnowView()
        case .music: MusicBoxView()
        case .surprises: SurprisesView()
        case .advent: AdventView()
        case .nightShow: NightShowSettingsView()
        case .settings: DarkModeSettingsView()
        }
    }
}
