# 0023: take Escape only while a surprise shows

## Status

Proposed

## Date

2026-12-24

## Context

A surprise can cover what the user works on. They want it gone with Escape or a click on it, from any app. The app must never take a click, and asks for no privacy permission unless the user turns on what needs it.

- A global `NSEvent` monitor or a `CGEventTap` that only listens for Escape needs the Accessibility or Input Monitoring permission. The key would then also reach the app in front.
- A Carbon hot key needs no permission, but the app in front doesn't get the key.
- An overlay that accepts clicks on the figures would take them from the window behind.
- A global `NSEvent` monitor for clicks needs no permission. It reports a click and can't hold it back. We checked this with a signed app that had no permissions.

## Decision

- `SurpriseStopper` registers Escape as a Carbon hot key only while a surprise plays on a screen where the user can see it. With the decorations behind the windows, it looks for a part of the surprise that no window covers. It gives the key back right after the press. A second Escape reaches the app in front.
- Escape has no setting, because a user loses at most one key press for each surprise.
- Two monitors report clicks, one for other apps and one for our own windows. The click always goes on to the window behind. `SurprisePicture` draws the show around the pointer to see whether a figure is there.
- The fade shortcut stops a surprise too, because it already means that the decorations are in the way.

## Consequences

- Whoever presses Escape without noticing the surprise has to press it again. In Vim, the first press leaves them in insert mode.
- Escape is taken for the whole length of a surprise, also in a moment when no figure is on the stage yet. Only with the decorations behind the windows does it wait until something shows.
- A click on a surprise also does what it does in the window behind it.
- Every new show can be clicked without extra work. A show that is only light in the sky says that it has no figures.
- If Apple removes Carbon's hot keys, Escape needs a permission, as the fade shortcut does ([0013](0013-hold-a-carbon-hot-key-to-fade-the-garland.md)).
