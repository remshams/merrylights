# 0016: show the music box in Now Playing

## Status

Proposed

## Date

2026-12-21

## Context

The user wants to see the song in macOS's Now Playing item and to pause it from there. macOS decides which app owns that item and the media keys. An app becomes a candidate when it registers for remote commands, and it wins when it says that it plays. Merrylights runs all day, and most of that time the user listens to something else or to nothing.

The music box could only stop. A stopped song has no place to go on from, so the pause button of macOS would have restarted the playlist.

## Decision

- `NowPlayingCenter` uses Apple's `MediaPlayer` framework. It registers for commands when the first song starts, not at launch.
- The jukebox pauses instead of stopping. `JukeboxStore` owns the place in the song, and `SpeakerPlayer` keeps the rendered samples of a paused song.
- `JukeboxStore.nowPlaying` holds everything macOS shows, so the rules stay in `MerryCore` and the adapter only translates.
- `Season` refuses a media key that would start the music within `Season.mediaKeyDelay` after the night show ended its music. The key press ends the show, and macOS delivers its command at about the same time.

## Consequences

- Until the user plays a song, the media keys belong to whichever player had them.
- A paused song stays in Now Playing until the user quits the app, and its samples stay in memory.
- macOS moves the progress bar by itself between two changes, so showing the song costs nothing per frame.
