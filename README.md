# voyager

A deep-space theme for an Arch + Hyprland desktop: a probe drifting through a starfield, from the disk unlock at boot to the lock screen and the wallpaper.

![preview](docs/preview.gif)

| Component | What you get | Install | Undo |
|---|---|---|---|
| [Plymouth](plymouth/plymouth.md) | Animated disk-unlock screen in the voyager sky: stars warp, blue-shift and signal rings pulse as you type | `sudo ./plymouth/install.sh` | [see docs](plymouth/plymouth.md#remove) |
| [Hyprland](hypr/hypr.md) | `hyprland.lua`: look (borders follow light/dark), [keys](#keys), window rules, idle lock; your own settings in `user.lua` | `./hypr/install.sh` | `--restore` |
| [hyprlock](hyprlock/hyprlock.md) | Lock screen over the same sky as the wallpaper, with ✦ password dots | `./hyprlock/install.sh` (after the wallpaper) | `--restore` |
| [Wallpaper](awww/awww.md) | The real sky around Voyager 1's true position, with every constellation star at its true brightness and color and the Milky Way; Voyager 2 is drawn at its true position too. In drag mode you turn the sky (lines, names in 中文/English) and set the view you like | `./awww/install.sh` | `--restore` |
| [eww](eww/eww.md) | Top bar on every monitor: workspaces, clock, wifi, volume, brightness, webcam (optional), battery, tray | `./eww/install.sh` | `--no-camera`, `--camera`, `--restore` |
| [dunst](dunst/dunst.md) | Notifications styled like the bar | `./dunst/install.sh` | `--restore` |

The images are stored with [Git LFS](https://git-lfs.com/): install it (`sudo pacman -S git-lfs`, then `git lfs install`) before cloning, or run `git lfs pull` in a clone made without it. The installers stop if an image is still an LFS pointer.

The constellation drawings in `awww/sky/figures/` are Johan Meuris's art from Stellarium, under the Free Art License 1.3 (see its `LICENSE.md`); everything else is MIT.

Each component installs on its own; pick the ones you want. Voyager's `hyprland.lua` binds keys to the bar, the lock screen and light/dark, so those keys need those components. Installers that replace a config file back it up first. Plymouth needs some boot setup first: read its [prerequisites](plymouth/plymouth.md#prerequisites).

## When something breaks

```bash
./doctor.sh            # every component
./doctor.sh eww        # just one
```

It changes nothing. For each component it checks the packages, whether the installed files still match this repo, and whether the daemons and bars are up. Every ✗ comes with the command that fixes it. Each component's doc also ends with an **If it breaks** table.

## Light and dark

The bar and the notifications have a light and a dark mode and switch together:

```bash
~/.local/bin/voyager-theme toggle       # flip
~/.local/bin/voyager-theme light|dark   # set
~/.local/bin/voyager-theme apply        # re-apply the current mode
~/.local/bin/voyager-theme              # show the current mode
```

Voyager's `hyprland.lua` binds `toggle` to `SUPER + T`. With a Hyprland config of your own, bind it with the full path, since `~/.local/bin` is often not on Hyprland's `PATH`.

The mode is saved in `~/.local/state/voyager/theme`; scripts should ask `voyager-theme` for it rather than read the file. Switching runs one small hook per component from `~/.local/share/voyager/theme.d/`, which the eww and dunst installers put there. If a hook fails, the others still run and the error tells you how to retry it.

## Hyprland

Voyager owns `~/.config/hypr/hyprland.lua` (and `hypridle.conf`); `./hypr/install.sh` writes it. Everything of your own (monitors, keyboard options, your apps and their keys, autostart) goes in `~/.config/hypr/user.lua`, which `hyprland.lua` loads last if it exists. Voyager never writes `user.lua`. Start Hyprland through uwsm (`uwsm start hyprland.desktop`): the bar, the wallpaper and hypridle are systemd user services that start with the session. [hypr/hypr.md](hypr/hypr.md) has a `user.lua` example.

### Keys

In Hyprland 0.57, binding a key twice runs both binds. To give one of these keys to something else, unbind it in `user.lua` first, with the string exactly as below (case matters):

```lua
hl.unbind("SUPER + Q")
hl.bind("SUPER + Q", hl.dsp.exec_cmd("foot"))
```

| Key (bind string) | Does |
|---|---|
| `SUPER + Q` | terminal (kitty) |
| `SUPER + R` | app launcher (`rofi -show drun`) |
| `SUPER + S` | screenshot of a region (`hyprshot -m region`) |
| `SUPER + L` | lock (hyprlock) |
| `SUPER + G` | hide / show the bars |
| `SUPER + H` | power menu |
| `SUPER + T` | light / dark |
| `SUPER + C` | close the window |
| `SUPER + M` | exit Hyprland |
| `SUPER + V` | float / tile the window |
| `SUPER + left`, `SUPER + right`, `SUPER + up`, `SUPER + down` | move focus |
| `SUPER + mouse:272`, `SUPER + mouse:273` | drag to move, to resize the window |
| `SUPER + 1` … `SUPER + 9`, `SUPER + 0` | go to workspace 1–9, 10 |
| `SUPER + SHIFT + 1` … `SUPER + SHIFT + 9` | move the window to workspace 1–9 |
| `SUPER + tab`, `SUPER + SHIFT + tab` | next, previous workspace |
| `SUPER + mouse_down`, `SUPER + mouse_up` | next, previous workspace |
| `XF86AudioRaiseVolume`, `XF86AudioLowerVolume`, `XF86AudioMute` | speaker volume, mute |
| `SHIFT + XF86AudioRaiseVolume`, `SHIFT + XF86AudioLowerVolume`, `SHIFT + XF86AudioMute` | mic volume, mute (only when there is a mic) |
| `XF86MonBrightnessUp`, `XF86MonBrightnessDown` | screen brightness |
| `XF86AudioPlay`, `XF86AudioPause`, `XF86AudioNext`, `XF86AudioPrev`, `XF86AudioStop` | media (playerctl) |

Volume, brightness and media keys also work on the lock screen. A 3-finger horizontal swipe switches workspaces.

## Packages

Each installer checks its own packages and prints the `pacman` line for what is missing; `./doctor.sh` does the same. **Bold** ones are required; without the others, parts don't work.

| Component | Packages |
|---|---|
| Hyprland | **hyprland**, **hypridle**, hyprlock, kitty, rofi, hyprshot, wireplumber, libpulse, brightnessctl, playerctl, glib2, adw-gtk-theme; uwsm to start it; the cursor themes are `rose-pine-cursor` and `rose-pine-hyprcursor` from the AUR |
| hyprlock | **hyprlock**, ttf-dejavu |
| Wallpaper | **awww**, **rust**, **hyprland**, noto-fonts-cjk |
| eww | `eww` from the AUR; hyprland, jq, socat, inotify-tools, libpulse, wireplumber, pavucontrol, iw (or NetworkManager), network-manager-applet, blueman, otf-geist-mono-nerd |
| dunst | **dunst**, libnotify, otf-geist-mono-nerd |
| Plymouth | **plymouth**, **mkinitcpio** |

Everything from the official repos at once:

```bash
sudo pacman -S --needed hyprland hypridle hyprlock uwsm kitty rofi hyprshot wireplumber libpulse brightnessctl playerctl glib2 adw-gtk-theme ttf-dejavu awww rust noto-fonts-cjk jq socat inotify-tools pavucontrol iw network-manager-applet blueman otf-geist-mono-nerd dunst libnotify plymouth mkinitcpio
```

## How the pieces fit

The components share a look and work on their own, with one link: the lock screen shows the wallpaper's sky. Each time voyager-sky sets the wallpaper (install, `voyager-sky apply`, leaving drag mode) it also writes `~/.local/state/voyager/lock.png`, the same view without the small probe, and hyprlock uses that as its background. Without the wallpaper, the lock screen is plain navy.

Each folder holds its files, an `install.sh`, a `check.sh` (used by `doctor.sh`) and a `deps` file listing the commands and fonts it needs.

```
plymouth/    boot unlock screen     (preview.sh tries it without rebooting)
hypr/        Hyprland config (hyprland.lua, which loads your user.lua) and hypridle
hyprlock/    lock screen
awww/        wallpaper: voyager-sky (Rust, drag mode + renderer), sky data, systemd unit
eww/         the bar and its systemd unit
dunst/       notifications
lib/         helpers shared by the scripts, voyager-theme
src/         the Plymouth generators; art/ the SVG artwork, sky/ the scripts that build awww/sky
docs/        preview.gif, recorded by src/gen-plymouth-preview.py
doctor.sh    runs every check.sh
```

Installed files follow the [XDG Base Directory spec](https://specifications.freedesktop.org/basedir-spec/latest/). The docs write the default folders; if you set an `XDG_*_HOME` variable, voyager uses that instead.

| Folder | Variable | What voyager keeps there |
|---|---|---|
| `~/.local/bin` | — | `voyager-sky`, `voyager-theme` |
| `~/.local/share` | `XDG_DATA_HOME` | `voyager/`: the sky data, the lock screen's probe and the light/dark hooks; `systemd/user/`: the wallpaper's two units and the bar's |
| `~/.local/state` | `XDG_STATE_HOME` | `voyager/`: the wallpaper, lock screen image, saved view and light/dark mode, the bar's log |
| `~/.cache` | `XDG_CACHE_HOME` | `voyager-sky/`: downloads, only if you rebuild the sky data |
| `~/.config` | `XDG_CONFIG_HOME` | `voyager/stars.json`, which you write; the configs of eww, dunst, hyprlock, Hyprland and hypridle, where those programs look for them; `hypr/user.lua` is yours |

A few things are kept in step by hand, because they change rarely:

- **Palette** (navy `#14141F`, mist `#D9D9F2`, indigo `#8B8FF0`, teal `#5EEAD4`, red `#FF3355`, and a few shades): defined in [`lib/palette`](lib/palette), which also lists every file that keeps a copy (eww, dunst, hyprlock, the Plymouth script, the SVGs). `src/voyager_art.py` and `awww/voyager-sky` (compiled in) read it directly; `./doctor.sh` checks the copies still match.
- **dunst `offset`**: its `50` leaves room for the eww bar's height.

## Power use

The wallpaper is a still image, and `voyager-sky listen` waiting for a long-press uses no CPU or GPU. [Drag mode](awww/awww.md#drag-mode) costs power only while it draws, which it does whenever something on the sky moves. Measured on an i5-1135G7 (Iris Xe), one 1920×1080 60 Hz screen, on AC. Each figure is the average over 3 minutes after the sky settled:

| Drag mode | What keeps it drawing | Package power | Over drag mode off | iGPU time | CPU time |
|---|---|---|---|---|---|
| Off (`listen` waiting) | nothing | 1.7 W | — | 0 % | 0 % |
| On, Turntable, toggles off | nothing | 1.6 W | ~0 | 0 % | 0 % |
| On, Turntable, lines on (`C`) | the lines' flicker, at 12 fps | 2.2 W | +0.5 W | 4 % | 1 % |
| On, Trackball, toggles off | the zodiac tour | 3.3 W | +1.6 W | 19 % | 5 % |
| On, Trackball, `C` `F` `E` `Q` on | the tour, every overlay | 3.5 W | +1.7 W | 24 % | 9 % |

Package power is the CPU and iGPU together (RAPL), not the screen or the rest of the laptop. The iGPU and CPU columns are the share of time `voyager-sky` used them.

- **Drawing is what costs, not drag mode being open.** Turning the lines, figures, ecliptic and equator on adds only about 0.2 W to a sky that is already redrawing.
- **The zodiac tour draws every frame.** In Trackball it starts 5 s after you stop touching drag mode, so drag mode left open in Trackball soon costs about +1.6 W.
- **The flicker is cheap on its own.** It is drawn at 12 fps when nothing else moves. Before that it was drawn every frame: 3.3 W, iGPU 19 %.
- **To leave drag mode open cheaply**, use Turntable (`T`) with the lines off.

A second monitor will cost more, since drag mode draws on every screen; it has not been measured. The tour rows were measured before the 12 fps change; the tour still draws every frame.
