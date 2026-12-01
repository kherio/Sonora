# Changelog

## v2.0.3

- Fix: after "Apply now" the Bluetooth audio could stay silent. Restarting `audioserver` can leave the A2DP path muted, so Sonora now waits for `audioserver` to come back and then restarts Bluetooth once (the headset reconnects by itself). This is a checkbox in the WebUI ("Restart Bluetooth when applying"), on by default.

## v2.0.2

- WebUI: visible feedback on every button. Buttons get a press effect, show a busy state while the command runs, vibrate briefly, and a toast reports success or failure when it finishes.

## v2.0.1

- Fix: the WebUI buttons did nothing on some managers. The page script is now wrapped so it cannot clash with globals defined by the host (for example `$`), and any script error is shown on the page instead of failing silently.

## v2.0

First public release of Sonora.

- Adds extra headphone volume (0 to +9 dB) for wired and Bluetooth headphones by patching the system volume curves (`STREAM_MUSIC` / `DEVICE_CATEGORY_HEADSET`). The speaker and phone calls are not touched.
- The boost is progressive: no change at the lowest volume step, the full gain at the maximum step.
- Apply changes without rebooting the phone (restarts `audioserver` only).
- Optional separate gain for wired headphones, applied through the codec mixer with a bundled static `tinymix`.
- Per-device Bluetooth profiles: a different gain for each Bluetooth headset.
- Safe mode: Sonora disables itself after 3 consecutive boots that do not complete. Emergency "0 dB" button in the WebUI and in the manager's Action button.
- WebUI with sliders, profile management and a diagnostics view.
- Migrates the configuration of the old "Headphone Boost" module and disables it.
