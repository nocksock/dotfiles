# Handoff: Razer Blade battery health and charge limiting

**Machine:** `blade` (Razer Blade 14, RZ09-0530, NixOS, config in `nixos/hosts/blade/`)
**Date:** 2026-12-01

## Goal

Find out whether the battery is wearing faster than it should, and set up a charge limit
(for example 80%) if this hardware supports one on Linux. The laptop spends most of its
time docked on AC.

## What we already know

Found while tracking down a clicking noise. That's fixed: Noctalia played its power-plug
chime, which woke a USB audio interface's relay. The fix is in
`linux-desktop/dot-local/share/sounds/noctalia-quiet/`.

- **Battery state flaps while on AC.** At ~96% with `AC0/online=1` throughout, the kernel's
  `BAT0/status` alternates every ~2 s between `Not charging` (`current_now=0`) and
  `Discharging` (`current_now=4000` µA, i.e. 4 mA at ~17 V, about 0.07 W). UPower samples it
  every 30 s, so its `battery_BAT0` state alternates between `fully-charged` (4) and
  `discharging` (2). `OnBattery` stays `false`.
- **Wear:** `cycle_count=151`, `charge_full=3766000` against `charge_full_design=4417000`.
  That's about **85% health after 151 cycles**, possibly high.
- **No kernel charge threshold:** `/sys/class/power_supply/BAT0/` has no
  `charge_control_end_threshold` or `charge_control_start_threshold`.
- openrazer is already used on this machine for keyboard backlight (commit `efde7f1`,
  "feat(blade): keyboard backlight control via openrazer").

## Questions to answer

1. **Is the 4 mA flapping harmful?** My guess is no: 4 mA is negligible and probably just
   the EC idling the charger at full charge rather than real micro-cycling. Verify it.
   Check whether `cycle_count` or `charge_now` drift during a day on AC, and whether the
   firmware already stops charging below 100% (it sits at 96%, not 100%).
2. **Is 85% after 151 cycles abnormal** for this pack? Compare against typical Li-ion
   wear and Razer Blade reports. Likely cause: sitting at ~100% on AC, often warm
   (dGPU and the AMD iGPU drive 4 displays).
3. **Can we set a charge limit on Linux?** Razer's Windows "Battery Health Optimizer"
   (Synapse) writes the limit to the EC. Options to investigate:
   - whether openrazer, or a newer version or fork of it, exposes a battery-health or
     charge-limit attribute for this model (check the sysfs attributes under the openrazer
     device, and upstream issues and PRs);
   - `razer-laptop-control` / `razer-laptop-control-no-dkms` / `librazerblade`, community
     tools that implement BHO over USB HID (check whether RZ09-0530 is supported);
   - whether the limit persists in the EC: set it once from Windows/Synapse or via a tool,
     and check that it survives reboots;
   - an ACPI/EC route if nothing else works (be careful).
4. If a mechanism exists, **wire it up declaratively** in `nixos/hosts/blade/` (a package
   plus a systemd oneshot at boot and after resume, if the setting doesn't persist).

## Useful commands

```sh
cat /sys/class/power_supply/BAT0/{status,capacity,current_now,voltage_now,charge_now,charge_full,charge_full_design,cycle_count}
upower -i /org/freedesktop/UPower/devices/battery_BAT0
upower --monitor-detail              # watch the 30 s state flips
ls /sys/bus/hid/drivers/razer*/*/    # openrazer sysfs attributes
```

## Constraints

- Ask before writing to the EC or running unknown vendor tools. A bad write here is hard
  to undo.
- Run `nixos-rebuild switch` from a TTY, not from inside the Hyprland session. A switch
  that restarts greetd kills the graphical session (this happened on 2026-11-30).
- Don't undo the Noctalia sound-theme fix. It's independent of this work.
