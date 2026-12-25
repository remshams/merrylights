# 0004: synthesize the music

## Status

Proposed

## Date

2026-12-16

## Context

The original played MIDI files through QuickTime's instruments. The lights should follow the tune, so the app has to know each note. Recordings would add megabytes, need a license and carry no note data.

## Decision

- Carols are written as short text notation in `CarolBook`. Only public-domain tunes ship.
- `MusicBox` adds up decaying sine partials to make three instruments.
- `MusicBox` first goes through the whole song to find its loudest place, because one volume has to fit all of it. It keeps none of the sound. The `Rendition` it returns calculates short pieces, and `SpeakerPlayer` asks for each a few seconds before it sounds. A whole song in memory took 27 MB for "Jingle Bells" and over 200 MB for ten minutes, and seeking copied the rest of it. The price is about one percent of a core more while a song plays.
- Notes that differ only in their start and loudness share one `Tone`. It keeps its sine waves at a few places instead of its samples, and goes on calculating from the nearest one. The samples of all tones would take about as much memory as the carol.
- In a file with many notes, those that ring on the same tone are added up first and calculated once. This rounds differently, so carols do without it.
- The user's MIDI files go through the same path.

## Consequences

- The lights and the sound come from the same notes, so they can't drift apart.
- No audio files ship.
- A song takes a moment to prepare before it starts. This happens away from the main actor.
- Added MIDI files sound like a music box, whatever instruments they name.
