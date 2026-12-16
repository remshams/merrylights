# 0008: follow the lock through macOS's announcements

## Status

Proposed

## Date

2026-12-16

## Context

On a MacBook Air the night show was still on the screen after an unlock. The log of the window server shows that it asked for the keyboard while the Mac was locked and was refused. Why the first input afterwards didn't end it isn't known. The app didn't know about the lock. It asked for the idle time several times a second and drew on.

macOS has no public call or notification for the lock. Many apps use the distributed notifications `com.apple.screenIsLocked` and `com.apple.screenIsUnlocked`, which Apple doesn't document. For the sleep of the display there are public notifications in `NSWorkspace`.

## Decision

- `ScreenWatch` listens to the two distributed notifications and the two of `NSWorkspace`. At the start of the app it reads the state once, because the app can start on a locked Mac. The key for that, `CGSSessionScreenIsLocked`, is undocumented too.
- `ScreenWatch` asks for immediate delivery. AppKit may hold distributed notifications back while an app isn't active, and Merrylights never is.
- `Season` decides what follows. While the Mac is locked or its display sleeps, the night show ends and the season's timers stop. Afterwards the idle time counts from zero, and a surprise that came due meanwhile gets a new time.
- The app never asks in between whether the Mac is still locked.

Asking for the session's state at every tick would need no notification. It would keep the app awake on a locked Mac, and the key is just as undocumented.

## Consequences

- On a locked Mac the season has no timer, and the overlay and the night show draw no frame. An open main window isn't part of this. Its previews stop only when macOS stops them.
- If Apple renames the notification of the lock, the app behaves as before this record: it draws on while the Mac is locked. If only the one for the unlock went missing, the decorations would stay away until the app starts again.
- `swift scripts/watch-lock.swift` prints the announcements and the idle time during a real lock. The tests can't lock a Mac, and posting the notification would reach every app on it.
