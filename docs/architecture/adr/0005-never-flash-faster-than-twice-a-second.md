# 0005: never flash faster than twice a second

## Status

Proposed

## Date

2026-12-16

## Context

More than three flashes a second can trigger seizures in people with photosensitive epilepsy. The lights surround the whole screen all day. The original had a free speed slider.

## Decision

- One place keeps the rule: `FlashLimit`, one for each light, right before the light is drawn. A light that wants to flash too early stays about as dark as it is until it may. When the garland changes, a light goes on with the flashes of the one that hung nearest to its place. The limit sees everything that changes a light: the pattern, the music, a takeover, a surprise, the fades and a setting that the user drags.
- The sources stay calm by themselves too, because a light that the limit holds back stutters:
  - No pattern and tempo turns a light on more than twice a second.
  - In "Sing along" a light answers a repeated note only when at least half a second has passed. It misses some notes of a fast tune.
  - A surprise may fade the lights, but never flicker them, because its flicker would multiply with the pattern's.
- Fireworks have no lights that a limit could hold back. Each rocket flares up once, softly, and the timetable keeps the bursts apart. All rockets count together, in the whole sky and in each part of it. One test counts the bursts of the timetable. Another counts flashes in the drawn pixels, where bursts that follow each other quickly would add up to one long flash.
- With Reduce Motion turned on, surprises don't start by themselves.

## Alternatives

Keep the rule only in the sources, as we did at first. Each of them was calm, but two together were not: a surprise on top of a pattern, one garland that took over from another, the music box that handed over to another app. Each pair needed its own fix, and dragging the tempo had none.

## Consequences

- The limit looks like a second copy of the rules in the sources. It isn't, because no source knows what the others do. Don't remove either.
- The limit covers the light of a charm. A fade still makes the picture of the charm see-through as often as the pointer or the shortcut asks for it, and most of a picture that the user added is no light.
- The limit only knows what it saw. When the user switches the lights off and on, it starts again.
- The fastest tempo is calmer than in the original.
- Tests in `TwinkleTests` count the flashes of every pattern and of every carol, and of random tempos and random songs ([0009](0009-check-rules-with-seeded-random-inputs.md)). A new pattern is covered without extra work.
