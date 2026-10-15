# Handy speech-to-text toggle via Hyprland

## Problem

Handy (speech-to-text, Tauri app, run from an AppImage) offers a global
shortcut setting, but its global-shortcut plugin cannot grab keys under
Wayland. The compositor has to own the key.

## Finding

Handy 0.9.7 accepts `--toggle-transcription`, `--toggle-post-process` and
`--cancel`. A second invocation forwards these to the running instance over
the session D-Bus name `com.pais.handy.SingleInstance`. Verified to work
through the `appimage-run` bubblewrap sandbox on this machine. No
`sendshortcut` forwarding is needed.

## Design

### Wrapper: `linux-desktop/dot-local/bin/handy`

POSIX sh. Finds the highest-versioned `Handy_*.AppImage`, looking in
`~/.local/bin` first and then `~/Downloads`. Runs
`exec appimage-run "$app" "$@"`. If nothing is found it reports via
`notify-send` and exits 1.

- No arguments: launches Handy.
- `--toggle-transcription`: toggles recording in the running instance, or
  starts Handy if none is running.

### Keybind: `hyprland/dot-config/hypr/lua/keymap.lua`

Under "Utilities and apps":

    hl.bind("SUPER + SHIFT + Comma", hl.dsp.exec_cmd("~/.local/bin/handy --toggle-transcription"))

Explicit path, matching the existing nox-menu binds.

### Autostart: `hyprland/dot-config/hypr/lua/autostart.lua`

Add `hl.exec_cmd("~/.local/bin/handy --start-hidden")` to the
`hyprland.start` handler.

## Deploy

Re-run stow for `linux-desktop` so the new script is linked into
`~/.local/bin`, then reload the Hyprland config.

## Verification

1. `~/.local/bin/handy --cancel` exits 0 and the Handy process count stays
   at one.
2. Press Super+Shift+Comma: the recording overlay appears. Press again:
   recording stops and the transcript is pasted.

## Out of scope

Push-to-talk (press/release binds), moving the AppImage out of
`~/Downloads`, a desktop entry in `nixos/modules/home-desktop.nix`. Handy's
internal shortcut setting is left alone; it has no effect on Wayland.

## Verification outcome (2026-10-03)

Confirmed via `~/.local/share/com.pais.handy/logs/handy.log`: each
Super+Shift+Comma press reaches Handy and flips recording. Two things can
make it look broken:

- Handy not running. The flag then launches Handy with its window instead
  of forwarding. Autostart covers this from the next login.
- No visible feedback. `overlay_style` is "none" in
  `~/.local/share/com.pais.handy/settings_store.json`; only the tray icon
  changes. Zero-sample recordings mean the default PipeWire source is
  silent (the Razer headset was, the internal mic was not). Both are user
  settings, not part of this change.

Handy's CLI path always toggles regardless of its `shortcut_activation`
setting (`send_external_input` forces Toggle mode). Hyprland's `pass`
dispatcher would allow hold-to-talk but needs a mapped Handy window; Handy
does not implement the portal GlobalShortcuts interface, so the `global`
dispatcher is not applicable.
