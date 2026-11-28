# TouchTrap

A tiny macOS menu bar app that guards your Mac while you're away. Arm it, step back, and if anyone touches your MacBook — types, taps the trackpad, moves the mouse or unplugs the charger — it plays a sound. Every new touch restarts the sound from the beginning.

## Using it

1. Open **TouchTrap**. A ✋ hand appears in your menu bar.
2. Click it and press **Start**. You get a 5-second countdown to step away.
3. The hand turns **red** — the trap is armed.
4. Someone touches your Mac → the sound plays (the icon becomes a red speaker). Another touch after a short pause restarts it.
5. Press **Stop** to disarm, or **Quit** to close the app.

| Menu bar icon | Meaning |
|---|---|
| ✋ outline | Off |
| ⏱ orange | Arming (countdown) |
| ✋ red | Armed — hands off! |
| 🔊 red | Someone touched it |

## Sounds

- Pick any audio file with **Choose…** (MP3, WAV, M4A, AIFF…). The file picker opens straight in this project's [`Sounds/`](Sounds/) folder.
- Drop your own sounds into `Sounds/` and rebuild — they're bundled into the app.
- **▶** previews the selected sound. Your choice is remembered between launches.
- The two included sounds (Siren, Alarm Beep) were generated in code for this project.

## What counts as a touch

- Any key, including modifier keys
- Moving the mouse / sliding a finger on the trackpad, clicking, scrolling
- Unplugging the charger

Continuous typing or moving counts as a single touch; a new touch after a short pause restarts the sound. Modern MacBooks don't expose a motion sensor to apps, so simply lifting the laptop without touching anything can't be detected.

## Private & light

- Sandboxed, no special permissions. It only checks *how long ago* the last input happened — it never reads what you type or where you click.
- It only does anything while armed (a tiny check ten times a second).
- About 2 MB on disk.

## Build & run

Requires macOS 14+ and the Swift 6 toolchain (Xcode command line tools).

```bash
./build.sh            # build build/TouchTrap.app
./build.sh --run      # build and launch from ./build
./build.sh --install  # build, copy to /Applications, and launch
```
