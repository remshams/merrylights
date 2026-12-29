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

While a tap runs, macOS shows a recording indicator in the menu bar, and no setting or API hides it. An indicator that never goes away looks like spying, and it can hide the one of another app. Nobody wants the app to listen to a call either.

macOS doesn't tell the app whether the user gave the permission. Without it, the tap starts without an error and delivers silence. While the question is on the screen, `AudioDeviceStart` blocks its caller.

## Decision

- `SystemAudioTap` opens a private global tap and an aggregate device in the app. Core Audio runs on a queue of its own, so the question never blocks the main thread.
- `ListeningStore` starts the tap only after the user turned on "Sing along with other apps". Nothing at launch, in the snapshots or in the tests starts it unless the switch is on.
- Only a tone proves the permission. `ListeningStore` saves the switch after the first tone, together with the identity that macOS gave the permission to, the designated requirement of the app's code signature. When the identity differs at launch, for example after an update of an ad-hoc signed build, the switch is off. So the question never comes at launch for a new identity.
- The tap starts as soon as the user turns the switch on, so that macOS asks at once. Afterwards it runs only while another app plays sound, no other app uses a microphone, the Mac isn't muted and the music box is silent. The tap would hear the box, which proves nothing, and the app lets the Mac sleep while the tap runs, which also covers the music box. The tap hears the apps before macOS mutes them, so the lights would dance to silence.
- After the first tone, lights on the screen must also sing along.
- `AudioProcesses` reads what the other apps do from the process objects and the output device of Core Audio, which needs no permission. A list of music apps would be simpler, but it would leave out videos and music in the browser.
- `ListeningStore` checks the other apps every `ListeningStore.checkInterval` instead of following a listener for each process, because processes come and go. The check runs on the queue of the tap, because Core Audio may block it while the question is open.
- While the tap is closed, the check first asks whether any output device runs, the default one or another, and asks about the processes only then. In silence, which is most of the day, asking about every process cost macOS's audio daemon far more than it cost the app. While the tap is open, the check always asks about the processes, because a call must close the tap even when nothing plays.
- A process counts as using a microphone only while it records and Core Audio names an input device for it, or can't tell. A process that only taps the sound of the Mac has none. On macOS 27, the system's own `com.apple.MediaRemoteUIService` may tap the sound for hours, also while the music is paused, and would keep the lights from ever singing along.
- Siri doesn't count as an app that uses a microphone, because it may wait for its name all day.
- `ToneDetector` turns the sound into the 12 tones with the Goertzel algorithm, in plain Swift in `MerryCore`. The sound stays in memory for a fraction of a second, and only tone numbers leave the tap.
- The lights rest for `Season.settling` whenever they start to follow something else: the music box, another app or nothing. A song that starts at another place, after a seek or going back, counts as something else. With `ToneLights.shortestRepeat`, no light flashes more than twice a second ([ADR 0005](0005-never-flash-faster-than-twice-a-second.md)).

## Consequences

- The app now asks for a privacy permission, but only after the user's switch.
- A build with another code signature identity starts with the switch off, and the user turns it on again. A build signed with the same identity keeps it.
- If the user removes the permission in System Settings or resets it with `tccutil` while the switch is saved, the app has no way to notice. macOS may ask again at the next launch. The hint under the switch explains how to allow the app.
- The indicator goes away in silence and in most calls. It stays for a few seconds after the sound ends, and longer for an app that keeps its output open. Chrome closed it about 13 seconds after a video was paused.
- The lights join, and the tap closes for a call or a muted Mac, up to `ListeningStore.checkInterval` late, or `Season.awayBeat` while the user is away. The output starts some 30 ms after an app says that it plays, so a check in between notices the app one check later.
- Core Audio doesn't list a hidden device, so an app that plays only to one goes unnoticed. An app that records only from one may go unnoticed too.
- An app that closes the microphone while the user is muted looks like any other app that plays, so the tap hears that call. An app that records from a microphone all day keeps the lights from singing along.
- The tap can't be tested automatically without the question appearing. The rules around it live in `MerryCore` and are tested there. A one-off end-to-end probe showed that the question waits for the switch.
- Detecting tones costs about a third of a percent of one core while music plays.
