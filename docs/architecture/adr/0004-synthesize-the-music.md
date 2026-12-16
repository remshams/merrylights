# 0004: synthesize the music

## Status

Proposed

## Date

2026-12-16

## Context

The original played MIDI files through QuickTime's instruments. The lights should follow the tune, so the app has to know each note. Recordings would add megabytes, need a license and carry no note data.

## Decision

- Carols are written as short text notation in `CarolBook`. Only public-domain tunes ship.
- `MusicBox` adds up decaying sine partials to make three instruments and renders a whole song to samples.
- The user's MIDI files go through the same path.

## Consequences

- The lights and the sound come from the same notes, so they can't drift apart.
- No audio files ship.
- A song takes a moment to render before it starts. This happens away from the main actor.
- Added MIDI files sound like a music box, whatever instruments they name.
