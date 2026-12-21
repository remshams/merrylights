import MerryCore
import SwiftUI

/// Turns the night wallpaper on and off. It shows nothing in an app that can't change the wallpaper.
struct NightWallpaperSwitch: View {
    @Environment(NightWallpaperStore.self) private var wallpaper

    var body: some View {
        if wallpaper.isAvailable {
            @Bindable var wallpaper = wallpaper
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Toggle("Night wallpaper", isOn: $wallpaper.isOn).toggleStyle(.switch)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let problem = wallpaper.problem {
                    Text(problem).font(TextRole.caption).foregroundStyle(.red).fixedSize(
                        horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// The part of the night show's page that puts the show on the lock screen.
struct NightWallpaperSection: View {
    @Environment(NightWallpaperStore.self) private var wallpaper

    var body: some View {
        if wallpaper.isAvailable {
            Section {
                NightWallpaperSwitch()
                Text(
                    "The village becomes your wallpaper and comes to life when you lock the screen. Your own wallpaper is back when you turn this off or quit Merrylights."
                )
                .font(TextRole.caption).foregroundStyle(.secondary)
            }
        }
    }
}
