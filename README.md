# TouchTrap

A tiny macOS menu bar app that guards your MacBook while you're away. Arm it, step back, and if anyone touches it — a tap, knock or bump anywhere on the body, or the keyboard and trackpad — it plays a sound. Every new touch restarts the sound from the beginning.

## Using it

1. Open **TouchTrap**. A little smiling ✋ hand appears in your menu bar.
2. Click it and press **Start**. You get a 5-second countdown to step away.
3. The hand turns **red** — the trap is armed.
4. Someone touches your Mac → the sound plays (sound waves appear next to the red hand). Another touch after a short pause restarts it.
5. Press **Stop** to disarm, or **Quit** to close the app.

| Menu bar icon | Meaning |
|---|---|
| Hand (menu bar colour) | Off |
| Orange hand | Arming (countdown) |
| Red hand | Armed — hands off! |
| Red hand with sound waves | Someone touched it |

## Sounds

- Pick any audio file with **Choose…** (MP3, WAV, M4A, AIFF…). The file picker opens straight in this project's [`Sounds/`](Sounds/) folder.
- Drop your own sounds into `Sounds/` and rebuild — they're bundled into the app.
- **▶** previews the selected sound. Your choice is remembered between launches.
- Included sounds: Siren and Alarm Beep (generated in code for this project), plus Faaah, Tada Phishhh, Wait a minute, What?Meme Thud, Yeah Boy and uwu_hannah.

## What counts as a touch

- **The body of the MacBook** — a tap, knock, push or bump anywhere. Even a light touch counts. Apple Silicon MacBooks have a built-in motion sensor (accelerometer); TouchTrap reads it about 100 times a second, filters out gravity, and reacts to anything just above the sensor's own resting jitter.
- **The keyboard, trackpad and mouse** — also on the lock screen (⌃⌘Q).

Plugging in or unplugging the charger is not a trigger by itself — only the physical touch of doing it is felt, like any other touch.

Continuous typing or moving counts as a single touch; a new touch after a short pause restarts the sound. TouchTrap briefly ignores the sensor right after the sound starts, so the speakers' own vibration can't set it off again.

Tip: arm it, then lock the screen with **Control-Command-Q** and leave the lid open. Closing the lid or pressing the power button puts the Mac to sleep, and nothing can run while it sleeps.

## Private & light

- Reads only the motion sensor and *how long ago* the last input happened — never what you type or where you click.
- No permission prompts. It isn't sandboxed, because macOS's sandbox blocks access to the motion sensor.
- Keeps the Mac awake while armed, so it can stay on guard.
- About 2 MB on disk.

## Leaves your Mac exactly as it found it

TouchTrap changes only one thing on your Mac: it switches on the motion sensor while armed. Before switching it on, it saves the sensor's original setting, and puts it back:

- when you press **Stop**
- when you **Quit** (or it's quit from Activity Monitor, `kill`, or by logging out)
- on the next launch, if it was ever force-quit or crashed while armed

Everything else ends with the app: the "stay awake" request, the sound, and the input timing it reads (read-only). Its only saved data is your sound choice. A restart also resets every sensor to factory state.

## Build & run

Requires macOS 14+ and the Swift 6 toolchain (Xcode command line tools).

```bash
./build.sh            # build build/TouchTrap.app
./build.sh --run      # build and launch from ./build
./build.sh --install  # build, copy to /Applications, and launch
```
