# Merrylights

**Remember when Macs had blinking Christmas lights around the screen? They're back, and now it snows.**

https://github.com/user-attachments/assets/f8738056-f441-4943-b34e-a0b6856c8c64

Merrylights hangs a garland around your screen and lets snow pile up on your windows. It sits on top of whatever you're doing and stays out of the way. Clicks go straight through, and the lights fade when your pointer is over them.

## Take the tour

https://github.com/user-attachments/assets/1fc7414b-eb08-4857-98e9-9bf60f4d6de9

**Build your own garland.** Mix bulbs, baubles, gingerbread and snowmen in the workshop, or hang up your own pictures.

![The workshop, where you build a garland](docs/screenshots/workshop.png)

**Play with the snow.** Shake a window and the snow falls off. Sweep it off the ground with your pointer.

![A shaken window throws its snow off](docs/screenshots/shake-off-the-snow.png)

**Let the lights sing along.** The built-in music box plays old carols, and each light glows with its note. The lights can follow Apple Music, Spotify or a video in your browser too.

**Take a break.** Leave your Mac alone for a few minutes and a snowy village takes over the screen.

![The night show with a snowy village and the garland around it](docs/screenshots/night-show.png)

There's an advent calendar with 24 doors, and a 1995 mode that draws everything in chunky pixels. There are also surprises. The video gives one away, and you'll have to wait for the rest.

## Private by default

Merrylights has no account, no tracking and no network access. It asks for one permission, and only if you want the lights to follow music from other apps. It listens for the notes and never records or saves the sound.

## Hang the lights

You need macOS 27 and Xcode 27. Run this in a copy of the repository:

```sh
python3 scripts/install-macos-app.py
```

It builds the app, puts it in `~/Applications` and starts it. Then look for the light bulb in your menu bar.

[User guide](docs/guide.md) · [Work on the code](docs/development.md) · [Architecture](docs/architecture/architecture.md)
