import AppKit
import MediaPlayer
import MerryCore

/// Shows the music box as "Now Playing" in the menu bar and in Control Center, and obeys their buttons, the media keys
/// and the buttons of headphones.
final class NowPlayingCenter {
    private let info = MPNowPlayingInfoCenter.default()

    /// Follows the jukebox and passes what the user asks for to `obey`.
    func start(_ jukebox: JukeboxStore, obey: @escaping @MainActor @Sendable (MediaCommand) -> Void) {
        Task { [weak self] in
            var takesCommands = false
            for await song in Observations({ jukebox.nowPlaying }) {
                guard let self else { return }
                // Only while there is a song, because macOS gives the media keys to an app that takes commands.
                if (song != nil) != takesCommands {
                    takesCommands.toggle()
                    if takesCommands { takeCommands(obey) } else { dropCommands() }
                }
                show(song)
            }
        }
    }

    private func show(_ song: NowPlaying?) {
        info.nowPlayingInfo = song.map(Self.details)
        info.playbackState = song.map { $0.isPlaying ? .playing : .paused } ?? .stopped
    }

    /// macOS moves the progress bar by itself, at the given rate.
    static func details(of playing: NowPlaying) -> [String: Any] {
        var details: [String: Any] = [
            MPMediaItemPropertyTitle: playing.song.title,
            MPMediaItemPropertyArtist: playing.song.origin,
            MPMediaItemPropertyPlaybackDuration: playing.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: playing.elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: playing.isSounding ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
        ]
        details[MPMediaItemPropertyArtwork] = artwork
        return details
    }

    private static let artwork: MPMediaItemArtwork? = {
        guard let icon = NSApplication.shared.applicationIconImage else { return nil }
        // macOS asks for the picture on a thread of its own.
        return MPMediaItemArtwork(boundsSize: icon.size) { @Sendable _ in icon }
    }()

    private func takeCommands(_ obey: @escaping @MainActor @Sendable (MediaCommand) -> Void) {
        for (command, meaning) in Self.commands {
            // Apple doesn't say which thread a command arrives on.
            command.addTarget { @Sendable event in
                guard let meaning = meaning(event) else { return .commandFailed }
                Task { @MainActor in obey(meaning) }
                return .success
            }
        }
    }

    private func dropCommands() {
        for (command, _) in Self.commands { command.removeTarget(nil) }
    }

    /// The commands of macOS and what each one means for the music box.
    private static var commands: [(MPRemoteCommand, @Sendable (MPRemoteCommandEvent) -> MediaCommand?)] {
        let center = MPRemoteCommandCenter.shared()
        return [
            (center.playCommand, { _ in .play }),
            (center.pauseCommand, { _ in .pause }),
            (center.togglePlayPauseCommand, { _ in .toggle }),
            (center.nextTrackCommand, { _ in .next }),
            (center.previousTrackCommand, { _ in .previous }),
            (
                center.changePlaybackPositionCommand,
                { ($0 as? MPChangePlaybackPositionCommandEvent).map { .seek($0.positionTime) } }
            ),
        ]
    }
}
