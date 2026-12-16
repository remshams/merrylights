# 0005: never flash faster than twice a second

## Status

Proposed

## Date

2026-12-16

## Context

More than three flashes a second can trigger seizures in people with photosensitive epilepsy. The lights surround the whole screen all day. The original had a free speed slider.

## Decision

- No pattern and tempo turns a light on more than twice a second.
- In "Sing along" a light takes half a second to fade to half its brightness, so a fast repeated note keeps it on.
- A surprise may fade the lights, but never flicker them, because its flicker would multiply with the pattern's.
- With Reduce Motion turned on, surprises don't start by themselves.

## Consequences

- The fastest tempo is calmer than in the original.
- Tests in `TwinkleTests` count the flashes of every pattern and of repeated notes. A new pattern is covered without extra work.
