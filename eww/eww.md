# eww bar

A top bar on every monitor, styled as a HUD: square cells, monospace text, a thin indigo frame. Teal means "ok" (wifi connected, charging, camera on), amber means a half-empty battery, red means low battery or no wifi. It has a [light and a dark mode](../README.md#light-and-dark).

- **Left:** power menu, clock, date, workspaces. Click a workspace to switch to it; each bar highlights the workspace on its own monitor.
- **Right:** wifi, [volume button](#volume), brightness, [webcam on/off](#webcam) (optional), battery (hover for time left), system tray (wifi and bluetooth menus come from `nm-applet` and `blueman-applet`, which start at login on their own).

A click outside the power menu or volume popup closes it.

## Install

```bash
./eww/install.sh
```

`eww` must be on `PATH`, the systemd user manager's included (AUR: `eww`, or build it). The installer lists any other packages the bar needs, copies everything to `~/.config/eww`, starts the bar as a systemd user service (see [Start](#start)) and writes voyager's keybinds to `~/.config/hypr/voyager.lua` (see [Keybinds](#keybinds)). An eww config of your own is first moved, as a whole, to `~/.config/eww.bak-<date>`. Running the installer again overwrites voyager's files without a backup, leaves other files there alone and reloads a running bar, so edit the bar in this repo, not in `~/.config/eww`.

`./eww/install.sh --no-camera` installs the bar without the webcam button. Later runs keep it out until you run `./eww/install.sh --camera`.

`./eww/install.sh --restore` removes the bar, its service and `voyager.lua`, and puts your own config back. If you had none, it only removes the bar. A `voyager.lua` of your own that the installer moved aside comes back too.

## Start

You need Hyprland started through [uwsm](https://github.com/Vladimir-csp/uwsm) (`uwsm start hyprland.desktop`), as for the [wallpaper](../awww/awww.md#install). The installer runs `bars.sh watch` as a systemd user service, `voyager-bars.service`. It starts with your graphical session, opens a bar on every monitor and follows monitors being plugged in or out. Each run of the installer restarts it, which leaves eww running: the bars and the tray icons stay. You don't add anything to `hyprland.lua`. If it still starts `bars.sh watch` from an older setup, remove that line (`./doctor.sh eww` finds it). Otherwise the two race at login, and the one that loses logs "already running" and exits.

```bash
systemctl --user restart voyager-bars   # restart the watcher (eww and its bars stay)
journalctl --user -u voyager-bars       # why it stopped
```

By hand:

```bash
~/.config/eww/scripts/bars.sh           # open a bar on every monitor now
~/.config/eww/scripts/bars.sh toggle    # hide / show all bars (for a keybind)
~/.config/eww/scripts/bars.sh restart   # restart eww and reopen the bars
~/.config/eww/scripts/popup.sh power_menu   # toggle a popup (power_menu or sound) on the focused monitor (for a keybind)
```

Use `bars.sh` rather than `eww open bar`: each bar needs to be told its monitor.

The bar's messages and errors go to `~/.local/state/voyager/eww.log` (the previous run's to `eww.log.old`), not to `eww logs`.

## Keybinds

The installer writes `~/.config/hypr/voyager.lua`. Voyager owns that file, so each run overwrites it. If you had a `voyager.lua` of your own, it is first copied to `voyager.lua.bak-<date>`. The file binds:

| Key | Does |
|---|---|
| Super+G | hide / show the bars (`bars.sh toggle`) |
| Super+H | power menu (`popup.sh power_menu`) |
| Super+T | light / dark ([`voyager-theme toggle`](../README.md#light-and-dark)) |

Load it from `hyprland.lua` with one line. It does nothing when the file is missing:

```lua
pcall(dofile, (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/voyager.lua")
```

To use other keys, change `eww/voyager.lua` in this repo and re-run the installer. If `hyprland.lua` loads the file, the installer also reloads Hyprland. Don't bind the same commands in `hyprland.lua` as well: each key would run twice, and a toggle that runs twice does nothing. `./doctor.sh eww` checks for this.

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

The speaker-wave button: left click opens a speaker + mic popup under it, right click opens pavucontrol. The popup controls whichever device is the default, and follows it when it switches (e.g. headphones connecting).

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
| No bar at all | `systemctl --user restart voyager-bars`, then `journalctl --user -u voyager-bars` or `eww.log` |
| No bar after login, but `bars.sh` by hand works | Hyprland was not started through uwsm: `uwsm start hyprland.desktop` |
| Bar on one monitor only | `systemctl --user restart voyager-bars` (it follows hotplug) |
| "another 'bars.sh watch' is already running" | `hyprland.lua` also starts it: remove that line, then `systemctl --user restart voyager-bars` |
| Super+G, Super+H or Super+T does nothing | `hyprland.lua` must load `voyager.lua`: see [Keybinds](#keybinds) |
| A Super+G, Super+H or Super+T toggle does nothing | `hyprland.lua` binds the key too, so it runs twice: remove that bind |
| A cell is empty (workspaces, brightness) | `eww.log`: it names the missing package or device |
| Volume and mic cells are empty, and `eww.log` repeats "Connection refused" | the sound server is not running: `./doctor.sh eww` gives the command that starts it |
| Bar looks wrong after a `git pull` | `./eww/install.sh` |
| Webcam button does nothing | add the sudoers rule above |
| Light/dark switch does not change the bar | `~/.local/bin/voyager-theme apply` shows the error |
