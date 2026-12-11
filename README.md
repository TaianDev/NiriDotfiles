# TaianDotFilesNiri

Personal dotfiles for **niri** (Wayland compositor) on **Fedora**, with a
Quickshell-based desktop shell (bar, launcher, hub, OSD, power menu, music and
network menus, notifications, lockscreen), matugen + pywal dynamic theming, and
an optional Spicetify (Spotify) theme driven by the same palette.

## Components

| Area | Tool |
| --- | --- |
| Compositor | `niri` |
| Shell | `quickshell` (bar, launcher, hub, notifications, network, music, OSD, power menu, lockscreen) |
| Idle/lock | `swayidle` + Quickshell lockscreen + Caffeine modes |
| Theming | `matugen` (primary) + `pywal`/`wal` (kitty) |
| Wallpaper | `awww` |
| OSD | Quickshell built-in (`modules/osd`, replaces `swayosd`) |
| Power menu | Quickshell `PowerPanel` (`wlogout` kept as an alternative) |
| Terminal | `kitty` (backup: `alacritty`) |
| Shell | `zsh` + `starship` + `zinit` (transient prompt) |
| Clipboard | `clipse` + `wl-clipboard` + Quickshell clipboard history |
| Spotify theming | Spicetify (optional, matugen-driven) |

## Requirements

See [`PACKAGES.md`](PACKAGES.md) for the essential Fedora packages. `install.sh`
installs them automatically.

## Install

```bash
./install.sh [--no-weak-deps] [--set-shell]
```

The script:

1. Installs the essential Fedora packages (see `PACKAGES.md`) with `dnf install`.
   - `--no-weak-deps` passes `--setopt=install_weak_deps=False` to dnf.
   - `--set-shell` sets zsh as the login shell (`chsh`).
2. Installs **JetBrainsMono Nerd Font** and the **Sunset-cursors** theme
   separately (they are intentionally *not* stowed).
   - For the cursor, set `SUNSET_CURSORS_SRC=/path/to/Sunset-cursors` if you
     keep a local copy.
3. Backs up conflicting configs (`~/.config/<pkg>`, `~/.zshrc`,
   `~/Pictures/Wallpapers`, `~/.config/xdg-desktop-portal/niri-portals.conf`).
4. Stows the packages with `--no-folding` (so generated files stay out of the repo).
5. Seeds the theme once with a wallpaper.
6. Enables `hyprpolkitagent` and `gnome-keyring`.

Packages that could not be installed are printed at the end and written to
`failed-packages.txt` (gitignored) for manual handling.

User applications (`alacritty`, `nemo`, `zen-browser`, `qt6ct`, tray applets,
Spotify + Spicetify, etc.) are **not** installed by the script; install them
manually.

Manual equivalent:

```bash
stow --no-folding niri quickshell wlogout matugen kitty gtk-3.0 gtk-4.0 \
     fastfetch zsh wallpapers spicetify clipse
```

## Stow packages

- `niri` → `~/.config/niri` (+ `~/.config/xdg-desktop-portal/niri-portals.conf`
  and `~/.config/xdg-desktop-portal/portals.conf`)
- `quickshell` → `~/.config/quickshell`
- `wlogout` → `~/.config/wlogout`
- `matugen` → `~/.config/matugen`
- `kitty` → `~/.config/kitty`
- `gtk-3.0`, `gtk-4.0` → `~/.config/gtk-3.0`, `~/.config/gtk-4.0`
- `fastfetch` → `~/.config/fastfetch`
- `zsh` → `~/.zshrc`
- `wallpapers` → `~/Pictures/Wallpapers`
- `spicetify` → `~/.config/spicetify` (matugen theme CSS; optional)
- `clipse` → `~/.config/clipse`

## Session

The session is started by **greetd** (with `tuigreet`) → **`niri-session`**, not
by running `niri` directly. `niri-session` runs niri as a systemd user service,
which activates `graphical-session.target`; that is what lets
`xdg-desktop-portal` (and therefore flatpaks) work.

This requires `greetd` enabled as the display manager and the default systemd
target set to `graphical.target`:

```bash
sudo systemctl enable greetd
sudo systemctl set-default graphical.target
```

## Shell features

Everything below lives in the Quickshell config (`quickshell/.config/quickshell`):

- **Bar** (`modules/bar`): workspaces, focused window, keyboard layout,
  resources (CPU/RAM), battery, update pill, network, tray, notifications,
  assistant, screenshot, power and music pills.
- **Launcher** (`modules/launcher`, `Super+R` / `Super+Shift+R`): apps,
  wallpapers, web search, clipboard history and an **emoji picker**
  (`EmojiView` + `assets/emoji.json`).
- **Hub** (`modules/hub`, `Super+A` home / `Super+S` date / `Super+D` tasks /
  `Super+Comma` settings): system stats, privacy toggles, calendar/notes/
  timers, quick settings (Caffeine, Night light) and a full **Settings** tab
  persisted to `settings.json`.
- **Music menu** (`Super+P`): now-playing card with artwork and marquee,
  cava visualizer, and an **audio profiles** tab (output/input selection and
  card profiles via PipeWire `pw-dump`/`wpctl`).
- **Network menu** (`Super+O`): Wi-Fi, Bluetooth and **VPN** tabs. VPN tunnels
  are WireGuard connections managed by NetworkManager (`nmcli`, no root needed).
- **OSD** (`modules/osd`): built-in volume, mic, brightness and media OSD.
  Replaces `swayosd`; the hardware media/brightness keys call
  `qs ipc call osd ...`.
- **Power menu** (`modules/power`, `Super+M`): lock/logout/suspend/reboot via
  `SessionService`. `wlogout` remains available as an alternative
  (`~/.config/wlogout/launcher.sh`).
- **Notifications** (`Super+N`): panel + toast popups with an outside-click
  catcher.
- **Assistant** (`Super+T`): notes and translation (`Super+Shift+T` translates
  the primary selection).

## Theming

- **matugen** generates: `~/.local/state/quickshell/Theme.qml` (Material 3
  tokens, including surface containers), `gtk-3.0/gtk.css`, `gtk-4.0/gtk.css`,
  `niri/colors.kdl` and `hyprmusic/colors.json`.
- Optional matugen templates ship in `matugen/templates/` but are **commented
  out** in `config.toml`: `wlogout/colors.css`, `spicetify` `color.ini` and
  `swayosd/style.css`. Enable the ones you use.
- **pywal** generates kitty colors (`~/.cache/wal/colors-kitty.conf`), which
  `kitty.conf` includes.
- `quickshell/scripts/apply_wallpaper.sh` orchestrates everything when you pick
  a wallpaper: `wal` + `matugen` → GTK light/dark sync (theme name and
  `color-scheme` via `gsettings`, apps reload in place) → `awww img` (supports
  `--fit crop|fit|stretch|no` for `--resize`).
- All generated files are **gitignored**; regenerate them with:

  ```bash
  matugen image /path/to/wallpaper.jpg --source-color-index 0
  wal -qste -i /path/to/wallpaper.jpg
  ```

## Idle, locking and Caffeine

- Locking always goes through a single helper:
  `~/.config/quickshell/scripts/session-lock.sh`, used by the niri keybind
  (`Super+L`), the Quickshell power menu (`SessionService`), `swayidle` (via
  `niri/.config/niri/scripts/idle.sh`) and `wlogout`.
- `idle.sh` builds the `swayidle` command from `~/.config/quickshell/idle.conf`
  (settings tab writes it). Defaults: lock after 8 min, suspend after 15 min,
  screen-off never, lock before sleep.
- **Caffeine** (`CaffeineService` + `caffeine.conf`) overrides the idle
  settings without an idle inhibitor:
  - `off` — normal idle behavior;
  - `full` — no lock, no suspend, no screen-off (swayidle exits);
  - `lock` — locking allowed, suspend and screen-off disabled.

## Spicetify (optional Spotify theming)

- The `spicetify` stow package provides a matugen-driven theme CSS at
  `~/.config/spicetify/Themes/matugen/user.css` (lightweight: colors, radii and
  soft shadows only, no blur/animations).
- The `spicetify` CLI itself is installed separately to `~/.spicetify` (it is
  not a dnf package); `zshrc` adds it to `PATH`.
- The matugen `color.ini` template exists
  (`matugen/templates/spicetify.ini`) but is commented out in `config.toml`;
  enable it (or run `spicetify` manually) to feed the palette.
- `niri/.config/niri/scripts/spicetify-watch.sh` toggles live theme reloads
  (`spicetify watch -s`). It needs the Flatpak Spotify started once with
  `--remote-debugging-port=9222 --remote-allow-origins=*`.

## Key bindings (selected)

| Bind | Action |
| --- | --- |
| `Super+Q` | Terminal (kitty) |
| `Super+R` | App launcher |
| `Super+Shift+R` | Wallpaper picker |
| `Super+N` | Notifications panel |
| `Super+A` / `Super+S` / `Super+D` | Hub: home / date / tasks |
| `Super+Comma` | Hub: settings |
| `Super+P` | Music menu |
| `Super+O` | Network menu (Wi-Fi / Bluetooth / VPN) |
| `Super+M` | Power menu (Quickshell) |
| `Super+L` | Lock |
| `Super+T` | Assistant (notes/translate) |
| `Super+Shift+T` | Translate primary selection |
| `Super+Shift+M` | Quit niri |
| `Super+E` | Files (nemo) |
| `Super+Tab` | niri overview |
| `Super+Escape` | Close shell popups |

Hardware keys (volume, mic mute, play/next/prev, brightness) route through the
built-in OSD (`qs ipc call osd ...`).

See `niri/.config/niri/TaianNiriM/keybinds.kdl` for the full list.

## Runtime state (gitignored)

`~/.config/quickshell/` holds runtime files that are never versioned:
`settings.json`, `idle.conf`, `caffeine.conf`, `wallpaper.json`, `alarms.json`,
`notes.json`, `launcher_usage.json` and the `session` marker.

## Notes

- `niri` requires the refresh rate in `monitors.kdl` to match
  `niri msg outputs` exactly.
- Do **not** set `GDK_BACKEND` globally: it breaks the screencast portal.
- `swayosd` is legacy: the OSD is built into Quickshell now. Its autostart
  entry and the hardware-key invocations were removed from the active config;
  `install.sh` still installs the package, but nothing uses it by default.
- `XDG_MENU_PREFIX "arch-"` is kept temporarily while this config is still
  being edited from Arch; remove it on Fedora if menus misbehave.
