# Merrylights

Remember when Macs had blinking Christmas lights around the screen? They're back, and now it snows.

https://github.com/user-attachments/assets/f8738056-f441-4943-b34e-a0b6856c8c64

Merrylights is a menu bar app that hangs a garland around the edge of your screen and lets snow settle on your windows. Clicks go through to the apps behind it, and the lights fade when your pointer is over them.

## Features

https://github.com/user-attachments/assets/1fc7414b-eb08-4857-98e9-9bf60f4d6de9

**Garlands.** Choose a ready-made garland, or build your own from all kinds of charms and your own pictures.

![The workshop, where you build a garland](docs/screenshots/workshop.png)

**Snow.** Snow settles on your windows and on the ground. Shake a window and the snow falls off, or sweep the ground with your pointer.

![A shaken window throws its snow off](docs/screenshots/shake-off-the-snow.png)

**Music.** A built-in music box plays English and German carols and songs for New Year, and the lights follow the notes. They can also follow Apple Music, Spotify or a video in your browser.

**Night show.** When your Mac is idle for a few minutes, a snowy village fills the screen.

![The night show with a snowy village and the garland around it](docs/screenshots/night-show.png)

**New Year.** From 27 December to 1 January the app counts down to New Year and plays songs that fit. The Settings page lets you choose Christmas or New Year for every day instead. On New Year's Eve the night show has fireworks from 18:00 to 02:00, with the big show at midnight, and the year begins with silent fireworks above your windows.

![Fireworks above a window with a letter to the new year, inside a garland of rockets, clocks, stars and bulbs](docs/screenshots/new-year-fireworks.png)

![The night show at midnight, with fireworks over the village and a lucky pig on top of the year 2027 in lights](docs/screenshots/new-year-night-show.png)

Merrylights also has an advent calendar, short animated surprises and a mode that draws the decorations in 1990s pixel style.

## Privacy

Merrylights has no account, no tracking and no network access. It needs one permission, and only if you want the lights to follow music from other apps. It listens for musical notes and doesn't record or save the sound.

## Installation

You need macOS 27 and Xcode 27. Run this in a copy of the repository:

```sh
python3 scripts/install-macos-app.py
```

The script builds the app, puts it in `~/Applications` and starts it. Merrylights then appears as a light bulb in the menu bar.

[User guide](docs/guide.md) · [Development guide](docs/development.md) · [Architecture](docs/architecture/architecture.md)
