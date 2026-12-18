# eww bar

A top bar on every monitor, styled as a HUD: square cells, monospace text, a thin indigo frame. Teal means "ok" (wifi connected, charging, camera on), amber means a half-empty battery, red means low battery or no wifi. It has a [light and a dark mode](../README.md#light-and-dark).

- **Left:** power menu, clock, date, workspaces. Click a workspace to switch to it; each bar highlights the workspace on its own monitor.
- **Right:** wifi, volume slider, [volume button](#volume), brightness, [webcam on/off](#webcam) (optional), battery (hover for time left), system tray (wifi and bluetooth menus come from `nm-applet` and `blueman-applet`, which start at login on their own).

A click outside the power menu or volume popup closes it.

## Install

```bash
./eww/install.sh
```

`eww` must be on `PATH`, Hyprland's included (AUR: `eww`, or build it). The installer lists any other packages the bar needs and copies everything to `~/.config/eww`. An eww config of your own is first moved, as a whole, to `~/.config/eww.bak-<date>`. Running the installer again overwrites voyager's files without a backup, leaves other files there alone and reloads a running bar, so edit the bar in this repo, not in `~/.config/eww`.

`./eww/install.sh --no-camera` installs the bar without the webcam button. Later runs keep it out until you run `./eww/install.sh --camera`.

`./eww/install.sh --restore` removes the bar and puts your own config back. If you had none, it only removes the bar.

## Start

```bash
~/.config/eww/scripts/bars.sh           # open a bar on every monitor now
~/.config/eww/scripts/bars.sh toggle    # hide / show all bars (for a keybind)
~/.config/eww/scripts/bars.sh restart   # restart eww and reopen the bars
~/.config/eww/scripts/popup.sh power_menu   # toggle a popup (power_menu or sound) on the focused monitor (for a keybind)
```

To start it at login and follow monitors being plugged in or out, add `bars.sh watch`:

```lua
local config = os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config"   -- hyprland.lua
hl.exec_cmd(config .. "/eww/scripts/bars.sh watch")                              -- in hyprland.start
```

Use `bars.sh` rather than `eww open bar`: each bar needs to be told its monitor.

The bar's messages and errors go to `~/.local/state/voyager/eww.log` (the previous run's to `eww.log.old`), not to `eww logs`.

## Detected automatically

Nothing needs editing per machine.

- **Battery:** the laptop's own battery, not a mouse or keyboard battery. No battery, no battery cell.
- **Backlight:** the panel's own (`intel_backlight`, `amdgpu_bl0`…) over the ACPI one, which often does nothing. None, and the brightness cell stays empty.
- **Wifi:** NetworkManager, or `iw` without it. Any interface name.
- **Monitors:** a bar on every monitor. The power menu opens on the monitor whose bar you clicked.
- **Webcam:** the first USB camera.

## Webcam

Leave the button out with `./eww/install.sh --no-camera`; then nothing below is needed.

The webcam button turns the camera off by disconnecting its USB device, which needs root. Allow exactly that without a password (`sudo visudo -f /etc/sudoers.d/webcam`):

```
<you> ALL=(ALL) NOPASSWD: /usr/bin/tee /sys/bus/usb/drivers/usb/unbind, /usr/bin/tee /sys/bus/usb/drivers/usb/bind
```

Without this rule the camera indicator still works, but the button does nothing.

## Volume

The speaker-wave button: left click opens a speaker + mic popup under it, right click opens pavucontrol. The bar and popup control whichever device is the default, and follow it when it switches (e.g. headphones connecting).

Each scroll notch moves the sliders by `volume_scroll_amount` (in `var.yuck`, in percent) through `:scroll-amount`, which needs an eww built with that addition to its `scale` widget.

## Change the look

- **Colors:** each mode is one map in `$modes` at the top of `eww.scss`. That file's header explains how the modes and contrast work.
- **Icons:** `icons/light/` holds the dark-ink icons used in light mode. Make the light-ink set for dark mode from them:

  ```bash
  for f in eww/icons/light/*.png; do magick "$f" -fill '#D9D9F2' -colorize 100 "eww/icons/dark/${f##*/}"; done
  ```

Then run `./eww/install.sh`.

## If it breaks

Start with `./doctor.sh eww`. Every bar script writes the reason it cannot work to `~/.local/state/voyager/eww.log`.

| Symptom | Do this |
|---|---|
| No bar at all | `~/.config/eww/scripts/bars.sh`, then read its error, or `eww.log` |
| Bar on one monitor only | `bars.sh` again; for hotplug, start it with `bars.sh watch` |
| A cell is empty (workspaces, volume, brightness) | `eww.log`: it names the missing package or device |
| Volume and mic cells are empty, and `eww.log` repeats "Connection refused" | the sound server is not running: `./doctor.sh eww` gives the command that starts it |
| Bar looks wrong after a `git pull` | `./eww/install.sh` |
| Webcam button does nothing | add the sudoers rule above |
| Light/dark switch does not change the bar | `~/.local/bin/voyager-theme apply` shows the error |
