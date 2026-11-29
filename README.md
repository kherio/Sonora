<p align="center"><img src="icon.png" width="128" alt="Sonora"></p>

# Sonora

Extra volume for wired and Bluetooth headphones on rooted Android (KernelSU / ReSukiSU / Magisk-compatible). Made and tested on a OnePlus 11.

Sonora raises the maximum headphone volume by up to **+9 dB**. It does this by shifting the system volume curve for headphones, so nothing is processed in software and the speaker and phone calls are left alone.

## Features

- **Wired and Bluetooth boost** from a single slider (0 to +9 dB).
- **Progressive gain**: quiet volume steps stay as they are, the full boost applies at the maximum step.
- **Apply without rebooting**: regenerates the curves and restarts only `audioserver` (1-2 s audio cut).
- **Separate wired gain** (experimental): applied through the codec mixer using a bundled static `tinymix`.
- **Per-device Bluetooth profiles**: a different gain for each Bluetooth headset.
- **Safe mode**: after 3 consecutive boots that do not complete, the module disables itself. There is also a "set everything to 0 dB" button in the WebUI and in the manager's Action button.
- **WebUI** with sliders, profile management and diagnostics.

## How it works

Android reads the headphone volume curves from `audio_policy_volumes.xml` / `default_volume_tables.xml` when `audioserver` starts. At boot, Sonora copies the original XML files, shifts the points of every `AUDIO_STREAM_MUSIC` + `DEVICE_CATEGORY_HEADSET` curve and mounts the patched copies over the originals. Changing the gain later rewrites the patched files in place and restarts `audioserver`.

Bluetooth absolute volume must be disabled (`persist.bluetooth.disableabsvol=true`) so that the phone, and not the headset, applies the curve. Sonora sets this by default; the checkbox in the WebUI controls it.

## Install

1. Download `Sonora-vX.Y.zip` from the [Releases](https://github.com/kherio/Sonora/releases) page.
2. Install it from your root manager and reboot once.
3. Open the module's WebUI, choose a gain and press **Apply now**.

Start low (+3 or +4 dB). More gain means more distortion and a real risk for your hearing and your headphones. Your ROM may already add some boost on its own.

## Safety and recovery

- Boot counter: 3 boots in a row without the audio service confirming it is alive create `/data/adb/sonora/disable` and Sonora stops patching.
- Manual: `touch /data/adb/sonora/disable` and reboot.
- Emergency reset: the Action button of the module, or `sh /data/adb/modules/sonora/action.sh`.

## Troubleshooting

Open **Diagnostics** in the WebUI. It prints the last boot log, the configuration, the mixer controls found and the headset curve the system is actually using. If the maximum step of the music curve is higher than before, the boost is active.

## Credits

`bin/tinymix` is a static arm64 build of [tinyalsa](https://github.com/tinyalsa/tinyalsa) (BSD 3-clause license).
