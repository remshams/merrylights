# 0016: show the music box in Now Playing

## Status

Proposed

## Date

2026-12-21

## Context

The user wants to see the song in macOS's Now Playing item and to pause it from there. macOS decides which app owns that item and the media keys. An app becomes a candidate when it registers for remote commands, and it wins when it says that it plays. Merrylights runs all day, and most of that time the user listens to something else or to nothing.

The music box could only stop. A stopped song has no place to go on from, so the pause button of macOS would have restarted the playlist.

## Decision

- `NowPlayingCenter` uses Apple's `MediaPlayer` framework. It registers for commands when a song starts, not at launch, and gives them up when there is no song.
- Every control of the user pauses instead of stopping. `JukeboxStore` remembers where a paused song goes on, and `SpeakerPlayer` keeps its rendered samples. The jukebox still stops for music that the night show brought to a silent Mac, for a removed file and for a playlist without a song that works.
- `JukeboxStore.nowPlaying` holds everything macOS shows, so the rules stay in `MerryCore` and the adapter only translates.
- `Season.obey` handles every command. It refuses one that would make the music box sound within `Season.mediaKeyDelay` after the night show ended its music. The key press ends the show, and macOS delivers its command at about the same time.

## Consequences

- Until the first song plays, the media keys belong to whichever player had them.
- A song the user paused stays in Now Playing until they quit the app or remove its file, and its samples stay in memory.
- macOS moves the progress bar by itself between two changes, so showing the song costs nothing per frame.
