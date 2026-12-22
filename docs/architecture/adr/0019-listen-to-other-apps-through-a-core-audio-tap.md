# 0019: listen to other apps through a Core Audio tap

## Status

Proposed

## Date

2026-12-22

## Context

The user wants the lights to sing along with whatever their Mac plays, such as Apple Music, not only with the music box. Until now the app asked for no privacy permission. It runs all day, so it must never ask at launch, and it must ask only after the user turned on what needs the permission.

macOS offers three ways to hear other apps:

- A Core Audio process tap with `CATapDescription` hears the mixed output of all apps. It needs the "Screen & System Audio Recording" permission, which macOS asks for when the tap starts to run.
- ScreenCaptureKit can capture the sound as well, but it needs the screen recording permission and shows the screen recording indicator.
- A virtual audio device, such as BlackHole, needs a driver and makes the user route their sound through it.

macOS doesn't tell the app whether the user gave the permission. Without it, the tap starts without an error and delivers silence. While the question is on the screen, `AudioDeviceStart` blocks its caller.

## Decision

- `SystemAudioTap` opens a private global tap and an aggregate device in the app. Core Audio runs on a queue of its own, so the question never blocks the main thread.
- `ListeningStore` starts the tap only after the user turned on "Sing along with other apps". Nothing at launch, in the snapshots or in the tests starts it unless the switch is on.
- Only a tone proves the permission. `ListeningStore` saves the switch after the first tone, together with the identity that macOS gave the permission to, the designated requirement of the app's code signature. When the identity differs at launch, for example after an update of an ad-hoc signed build, the switch is off. So the question never comes at launch for a new identity.
- Until the first tone, the tap runs so that macOS asks at once. After the question it stops while the music box plays, and it ignores tones while the box plays. The tap would hear the box, which proves nothing, and the app lets the Mac sleep while the tap runs, which also covers the music box.
- After the first tone, the tap runs only while lights on the screen sing along and the music box is silent.
- `ToneDetector` turns the sound into the 12 tones with the Goertzel algorithm, in plain Swift in `MerryCore`. The sound stays in memory for a fraction of a second, and only tone numbers leave the tap.
- The lights rest for `Season.settling` whenever they start to follow something else: the music box, another app or nothing. A song that starts at another place, after a seek or going back, counts as something else. With `ToneLights.shortestRepeat`, no light flashes more than twice a second ([ADR 0005](0005-never-flash-faster-than-twice-a-second.md)).

## Consequences

- The app now asks for a privacy permission, but only after the user's switch.
- A build with another code signature identity starts with the switch off, and the user turns it on again. A build signed with the same identity keeps it.
- If the user removes the permission in System Settings or resets it with `tccutil` while the switch is saved, the app has no way to notice. macOS may ask again at the next launch. The hint under the switch explains how to allow the app.
- The tap can't be tested automatically without the question appearing. The rules around it live in `MerryCore` and are tested there. A one-off end-to-end probe showed that the question waits for the switch.
- Detecting tones costs about a third of a percent of one core while music plays.
