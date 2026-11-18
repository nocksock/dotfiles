# Hyprland keymap overview

Format:

```
<bind>: action
<bind>: submap "<name>"
    <key>: action; action
```

Every submap also has `escape: reset`. Submaps are one-shot unless noted:
the key's last action is `reset`.

## Primary layer

```
alt+print: copy current monitor
ctrl+alt+delete: exit hyprland
ctrl+print: copy all monitors
print: copy area
super+1-9: focus workspace <n> (pressing the current one goes back to the previous)
super+[: previous workspace
super+]: next workspace
super+(: previous tab
super+): next tab
super+alt+c: vicinae clipboard history
super+apostrophe: rebalance all splits on workspace to 1:1
super+arrows: focus window left/down/up/right
super+backslash: 1password
super+backspace: toggle special "hidden"
super+c: pseudo; resize 1536x1080; center
super+comma: toggle special "term"
super+ctrl+0: reset cursor zoom
super+ctrl+1-9: move window to workspace <n>
super+ctrl+[: move tab back
super+ctrl+]: move tab forward
super+ctrl+comma: move window to special "term" (silent)
super+ctrl+d: kitty lazydocker
super+ctrl+delete: move window to special "hidden" (silent)
super+ctrl+equal: cursor zoom in
super+ctrl+h/j/k/l: move window left/down/up/right
super+ctrl+m: wiremix (floating kitty)
super+ctrl+minus: cursor zoom out
super+ctrl+n: nox-menu notes '!!'
super+ctrl+period: move window to special "notes"
super+ctrl+r: split ratio 1:1
super+ctrl+space: vicinae emoji search
super+ctrl+tab: cycle workspace layout (scrolling, dwindle, master, monocle)
super+d: nox-menu
super+delete: dismiss active notifications (noctalia)
super+equal: resize width +100
super+escape: toggle aside workspace on the Dell monitor
super+f: fullscreen (maximize, mode 1)
super+f10: keyboard light toggle
super+f11: keyboard light down
super+f12: keyboard light up
super+f8: brightness 10%
super+f9: brightness 50%
super+g: submap "groups"
    0: focus last tab; reset
    1-9: focus tab <n>; reset
    ctrl+h/l: move into (or create) group left/right; reset
    t: toggle group; reset
    x: toggle lock on active group; reset
super+grave: cycle next window; bring to top
super+h/j/k/l: focus window left/down/up/right (arrow keys to the super+tab switcher while it is open)
super+lmb: drag window
super+m: float; resize 1536x1080; center
super+minus: resize width -100
super+n: nox-menu notes
super+o: submap "layout"
    1: gaps 0; reset
    f: fullscreen state internal=-1 client=2; reset
    h/j/k/l: preselect left/down/up/right; reset
    m: workspace layout master; reset
    s: swap split; reset
    x: toggle pin; reset
super+p: toggle pseudo
super+period: toggle special "notes"
super+q: close window
super+r: toggle split
super+return: kitty
super+rmb: resize window
super+s: submap "screenshots"
    4/5: same as s/w (with ctrl/alt too); reset
    a: all monitors into the annotation editor; reset
    alt+a: copy + save all monitors; reset
    alt+s: copy + save selection; reset
    alt+w: copy + save current monitor; reset
    ctrl+a: copy all monitors; reset
    ctrl+s: copy selection; reset
    ctrl+w: copy current monitor; reset
    s: selection into the annotation editor; reset
    w: current monitor into the annotation editor; reset
super+scroll down: cursor zoom in
super+scroll up: cursor zoom out
super+semicolon: toggle special "term"
super+shift+0: focus last tab
super+shift+1-9: focus tab <n>
super+shift+[: previous tab
super+shift+]: next tab
super+shift+comma: handy toggle transcription
super+shift+ctrl+h/j/k/l: move window to monitor left/down/up/right
super+shift+delete: lock (noctalia)
super+shift+e: fuzzel yes/no prompt; exit hyprland on yes
super+shift+equal: resize height +100
super+shift+escape: dpms off (all monitors off until next input)
super+shift+f: fullscreen state internal=3 client=0
super+shift+g: toggle group
super+shift+h/j/k/l: focus monitor left/down/up/right
super+shift+i: submap "group_into"
    h/j/k/l: move into (or create) group left/down/up/right; reset
super+shift+minus: resize height -100
super+shift+n: vim ~/now
super+shift+o: move window out of group
super+shift+p: wl-mirror the focused monitor
super+shift+slash: window-switcher (fuzzel, type to search; recent first)
super+shift+space: fuzzel
super+slash: keybind overview (fuzzel, type to search; from this file)
super+space: vicinae
super+tab: recent window switcher (noctalia; tab/shift+tab/arrows step, release super to pick)
super+v: toggle float; resize 1200x960
```

## Hardware keys

```
xf86audiolowervolume: volume -10% (noctalia, with OSD)
xf86audiomicmute: toggle mic mute (noctalia)
xf86audiomute: toggle mute (noctalia)
xf86audionext: next track
xf86audiopause: play/pause
xf86audioplay: play/pause
xf86audioprev: previous track
xf86audioraisevolume: volume +10% (noctalia, with OSD)
xf86monbrightnessdown: brightness -10% (noctalia, with OSD)
xf86monbrightnessup: brightness +10% (noctalia, with OSD)
```

## Events

```
lid closed: disable laptop panel
lid opened: restore laptop panel
lid switch: lock (noctalia)
```

## Notes

- Screenshots are Noctalia's (`noctalia-screenshot` in linux-desktop/dot-local/bin):
  its output policy is global, so the script passes the mode (copy/save/edit) to
  the `[shell.screenshot]` pipe hook. Saves go to `~/Pictures/screenshots`.
- Locking, notifications, OSDs and the `super+tab` switcher come from Noctalia v5
  (`linux-desktop/dot-config/noctalia/config.toml`); binds call `noctalia msg ...`.
- While a submap is active, Noctalia shows its keys at the bottom of the screen
  (`noctalia-plugins/submap`). Submaps in `lua/keymap.lua` bind through
  `submap_binder`, so each key and its label are defined together.

## Changes from the current config

- Removed: `super+alt+4/5` (now in screenshots), `super+c` center, `super+ctrl+p`
  (now layout `f`), `super+ctrl+f`, `super+ctrl+semicolon`, `super+ctrl+slash`,
  `super+slash`, `super+ctrl+v` (now layout `x`, and actually dispatched),
  `super+shift+u` (now groups `x`), `super+g` "gaps" (now layout `1`), obsidian on `super+ctrl+comma`.
- Moved: toggle special "hidden" from `super+delete` to `super+backspace`.
- New: `super+shift+slash` searchable window switcher (`~/.local/bin/window-switcher`).
- Renamed: `super+o` "launch_submap" to "layout"; swap split moves from `x` to `s`.
- Changed: `super+shift+delete` swaylock to hyprlock; `super+shift+e` asks first;
  `super+tab` becomes a recent window switcher; `super+v` no longer centers.
- New: `super+g` "groups", `super+s` "screenshots".
