# 0022: one app for two occasions

## Status

Proposed

## Date

2026-12-23

## Context

The app decorated for Christmas on every day of the year. On 27 December it said "363 sleeps until Christmas". It should also fit the days up to 1 January, with a countdown and later with surprises, a greeting, charms and songs of their own.

Most of the app doesn't care what is celebrated. The snow, the drawing, the music box and the night show work the same way. Only some rules and texts differ.

Other ways to get there:

- A second app for New Year. It would share nearly all the code, and the user would have to swap the apps twice in a week.
- A list of holidays with themes, which could also hold Easter or Halloween. The snow and the village don't fit those, and nobody asked for them.
- One stored value for the current occasion that a timer switches at midnight. The Mac can sleep through the timer, and the clock can change.

## Decision

- The app has two occasions, Christmas and New Year. New Year is 27 December to 1 January in the user's calendar, and every other day is Christmas.
- `OccasionStore` owns the rule and the user's choice between "Automatic", "Christmas" and "New Year". It keeps no current occasion. Who needs one asks with a date it already has, such as the time of a `TimelineView` or a tick.
- What belongs to an occasion stays in the feature that owns it.
- Snapshots, the tests of the app and the end-to-end tests choose an occasion, so their result doesn't depend on the day.

## Consequences

- Midnight needs no timer, and a Mac that wakes up on another day shows the right occasion.
- Code that asks once and keeps the answer is wrong after midnight. SwiftLint's `today_in_a_view` finds only views that ask with the current time.
- Two places that ask with different dates can disagree for a moment. The pages ask once a minute.
- A third holiday would need a new decision, because the rule has only two answers.
