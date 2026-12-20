# Hyprland config

Voyager's `~/.config/hypr/hyprland.lua` (Hyprland 0.57 or later, Lua config) and `hypridle.conf`. They give you the look, the keys, the window rules and the idle lock. Your own settings go in `~/.config/hypr/user.lua`, which `hyprland.lua` loads last.

- **Look:** 1 px gaps and borders, rounding 3, blur and shadow on, dwindle layout, voyager's animations. The borders follow [light and dark](../README.md#light-and-dark): teal to indigo in dark mode, indigo to navy in light mode.
- **Keys:** listed in the [README](../README.md#keys), in the exact form `hl.unbind` needs.
- **Rules:** apps can't maximize themselves, and an XWayland drag fix. A 3-finger horizontal swipe switches workspaces.
- **Autostart:** sets the GTK dark scheme, the `adw-gtk3` theme and the `BreezeX-RosePine-Linux` cursor (size `$XCURSOR_SIZE`, else 24). The bar, the wallpaper and hypridle start as systemd user services, so Hyprland must be started through [uwsm](https://github.com/Vladimir-csp/uwsm) (`uwsm start hyprland.desktop`).
- **Input and monitors:** `us` keyboard layout with no options; every monitor at its preferred mode, placed automatically.
- **Idle (hypridle):** on battery, lock at 30 min, screen off at 40, suspend at 60. On AC: 5 h, 5.5 h, 6 h. It also locks before sleep.

## Install

```bash
./hypr/install.sh
```

The installer checks the packages (see [Packages](../README.md#packages)). It then copies `hyprland.lua` and `hypridle.conf` to `~/.config/hypr`, first backing up any of your own to `<file>.bak-<date>`. It enables `hypridle.service`, reloads a running Hyprland and prints any config errors. Running it again overwrites voyager's files without a backup, so change them in `user.lua`, not in place.

The cursor theme comes from the AUR (`rose-pine-cursor`); the installer warns if it is missing.

`./hypr/install.sh --restore` removes voyager's two files and puts your backups back. `user.lua` stays.

## user.lua

`~/.config/hypr/user.lua` is yours: voyager never writes it. It runs after everything in `hyprland.lua`, with the same `hl` API, so it can add or change anything:

```lua
-- your laptop panel at scale 1
hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1 })

-- your input options, and blur and shadow off to save power
hl.config({
    input = { kb_options = "caps:escape", touchpad = { natural_scroll = true } },
    decoration = { blur = { enabled = false }, shadow = { enabled = false } },
})

-- your apps on keys voyager leaves free
hl.bind("SUPER + B", hl.dsp.exec_cmd("firefox"))

-- a different terminal on voyager's key: binding a key twice runs both binds,
-- so unbind voyager's first, with the exact string from the README
hl.unbind("SUPER + Q")
hl.bind("SUPER + Q", hl.dsp.exec_cmd("foot"))

-- your autostart
hl.on("hyprland.start", function() hl.exec_cmd("fcitx5 -d") end)
```

A mistake in `user.lua` shows as a Hyprland config error. Everything voyager set before it still applies.

## If it breaks

Start with `./doctor.sh hypr`.

| Symptom | Do this |
|---|---|
| Red config error bar after a change | `hyprctl configerrors`, usually a line in `user.lua`, then `hyprctl reload` |
| A key runs two things | `user.lua` binds a key voyager binds: `hl.unbind` it first |
| Borders don't change with light/dark | `~/.local/bin/voyager-theme apply` shows the hook's error |
| Screen never locks when idle | `systemctl --user enable --now hypridle` |
| Cursor is the default arrow | install `rose-pine-cursor` (AUR), then log in again |
| Bar, wallpaper missing after login | Hyprland was not started through uwsm: `uwsm start hyprland.desktop` |
