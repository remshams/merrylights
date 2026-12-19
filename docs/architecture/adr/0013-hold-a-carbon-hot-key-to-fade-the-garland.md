# 0013: hold a Carbon hot key to fade the garland

## Status

Proposed

## Date

2026-12-18

## Context

The user wants to fade the whole garland for as long as they hold a shortcut, from any app. The app must know both when the keys go down and when they come up. It has asked for no privacy permission so far, and it must never steal the focus.

macOS offers three ways to see keys outside the app:

- A global `NSEvent` monitor or a `CGEventTap` sees every key, but needs the Accessibility or Input Monitoring permission.
- Polling `CGEventSource.keyState` at each frame works only with Input Monitoring on current macOS, and costs a call every frame.
- `RegisterEventHotKey` from Carbon reports the press and the release of one combination, needs no permission and leaves the focus where it is.

## Decision

- `FadeHotKey` registers the fade shortcut with `RegisterEventHotKey` and installs one Carbon event handler for the press and the release.
- The shortcut needs two of ⌃, ⌥ and ⌘, which `Shortcut` checks. With one of them it would take a key that other apps use: ⌥ types special characters, ⌃ sends control keys in the terminal, and ⌘ runs menu commands such as copy. macOS also refuses hot keys with only ⌥ or ⌥⇧.
- `FadeHotKey` passes each press and release with Carbon's event time to `FadeSwitch`, which also locks the fade after a double tap. A release can get lost, for example when the screen locks while the keys are down, or arrive after a frame already saw the keys up. So once the shortcut's modifier keys are up, `FadeHotKey` counts the press as released.
- The user records the keys on the "Lights" page. A local `NSEvent` monitor reads them while the app's window has the focus, which needs no permission either.

## Consequences

- The app still asks for no permission.
- While the app runs, the shortcut doesn't reach other apps. When another app registered it first, the registration fails and the "Lights" page says so.
- A shortcut needs a key besides the modifiers. Holding only ⌃⌥ can't fade the garland.
- Carbon's hot key calls are old but still the only permission-free way. If Apple removes them, the shortcut needs a new adapter and a permission.
