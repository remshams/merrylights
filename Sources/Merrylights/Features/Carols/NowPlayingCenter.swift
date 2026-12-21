import AppKit
import MediaPlayer
import MerryCore

/// Shows the music box as "Now Playing" in the menu bar and in Control Center, and obeys their buttons, the media keys
/// and the buttons of headphones.
final class NowPlayingCenter {
    private let info = MPNowPlayingInfoCenter.default()

    /// Follows the jukebox. `mayPlay` tells whether a button may make it sound now.
    func start(_ jukebox: JukeboxStore, mayPlay: @escaping @MainActor () -> Bool) {
        Task { [weak self] in
            var takesCommands = false
            for await song in Observations({ jukebox.nowPlaying }) {
                guard let self else { return }
                // Not earlier, because an app that takes commands can get the media keys of the player in use.
                if song != nil, !takesCommands {
                    takeCommands(for: jukebox, mayPlay: mayPlay)
                    takesCommands = true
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

    private func takeCommands(for jukebox: JukeboxStore, mayPlay: @escaping @MainActor () -> Bool) {
        let commands = MPRemoteCommandCenter.shared()
        Self.obey(commands.playCommand) { if mayPlay() { jukebox.start() } }
        Self.obey(commands.pauseCommand) { jukebox.pause() }
        Self.obey(commands.togglePlayPauseCommand) { if mayPlay() { jukebox.toggle() } }
        Self.obey(commands.nextTrackCommand) { if mayPlay() { jukebox.next() } }
        commands.changePlaybackPositionCommand.addTarget { @Sendable event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            let seconds = event.positionTime
            Task { @MainActor in jukebox.seek(to: seconds) }
            return .success
        }
    }

    /// Runs `action` on the main actor. Apple doesn't say which thread a command arrives on.
    private static func obey(_ command: MPRemoteCommand, _ action: @escaping @MainActor @Sendable () -> Void) {
        command.addTarget { @Sendable _ in
            Task { @MainActor in action() }
            return .success
        }
    }
}
