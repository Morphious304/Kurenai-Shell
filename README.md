<div align="center">

<h1>紅 &nbsp;KURENAI</h1>

<p><b>A Japanese, anime-inspired desktop shell for Hyprland, built on Quickshell.</b><br>
Vermilion on charcoal. Bone-white type. One look from the bar to the lock screen.</p>

<p>
  <img alt="Arch Linux" src="https://img.shields.io/badge/Arch_Linux-242424?style=for-the-badge&logo=archlinux&logoColor=F4E8BE">
  <img alt="Hyprland 0.55+ (Lua config)" src="https://img.shields.io/badge/Hyprland_0.55%2B-F04436?style=for-the-badge&logoColor=white">
  <img alt="Quickshell" src="https://img.shields.io/badge/Quickshell-242424?style=for-the-badge&logoColor=F4E8BE">
  <img alt="MIT licence" src="https://img.shields.io/badge/licence-MIT-242424?style=for-the-badge&logoColor=F4E8BE">
  <img alt="Made with AI" src="https://img.shields.io/badge/made_with-AI_help-B8281E?style=for-the-badge">
</p>

<img src="assets/hero-quick-settings.jpg" alt="KURENAI quick settings over a mountain wallpaper" width="100%">

</div>

> [!IMPORTANT]
> **This project was made with the help of artificial intelligence.**
> The design direction, the testing on a real machine and the decisions are the author's. The code, the scripts and the documentation
> were written with **Claude** (an AI assistant made by Anthropic). Treat it like any other config you download:
> read before you run, and keep the backups the installer makes. See [What is tested and what is not](#what-is-tested-and-what-is-not) for what was and was not run.

---

## At a glance

| | |
|---|---|
| **What it is** | A complete desktop shell: top bar, notifications, launcher, quick settings, media, calendar, clipboard history, system monitor, power menu, shortcuts page, lock screen and a Settings app |
| **Platform** | **Arch Linux** (or an Arch-based distro), **Wayland**, **Hyprland 0.55 or newer** using the new **Lua** config |
| **Built on** | [Quickshell](https://quickshell.org) (QML). No Waybar, no eww, no GTK shell |
| **Written and used on** | ThinkPad P53, hybrid Intel UHD 630 + NVIDIA Quadro T2000, SDDM, PipeWire, NetworkManager, kitty |
| **Screenshots** | Hyprland 0.57.2, kitty 0.51.1 |
| **Safe by design** | The installer is a terminal menu that shows every package and every change first and waits for your OK. It backs up first, never replaces your `hyprland.lua` (single marked lines only), and everything it switches on can be undone |
| **Kept as is** | Your `hyprland.lua` is never replaced (KURENAI adds single marked lines), and **Rofi stays** as the fallback launcher |

---

## Look

<table>
<tr>
<td width="50%"><img src="assets/launcher-apps.jpg" alt="Launcher, Apps tab"><br><sub><b>Launcher</b>: Apps, Run, Prime and Walls tabs. <code>SUPER + SPACE</code></sub></td>
<td width="50%"><img src="assets/launcher-wallpapers.jpg" alt="Launcher, Walls tab"><br><sub><b>Walls tab</b>: thumbnails of every wallpaper in your folder; Enter sets one</sub></td>
</tr>
<tr>
<td width="50%"><img src="assets/launcher-prime.jpg" alt="Launcher, Prime tab"><br><sub><b>Prime tab</b>: start an app on the NVIDIA GPU with <code>prime-run</code></sub></td>
<td width="50%"><img src="assets/shortcuts.jpg" alt="Keyboard shortcuts page"><br><sub><b>Shortcuts page</b>: reads your real config, so it can never go stale. <code>SUPER + /</code></sub></td>
</tr>
<tr>
<td width="50%"><img src="assets/lock-screen.jpg" alt="Lock screen"><br><sub><b>Lock screen</b>: its own process, password or fingerprint, a vertical 余波 tag</sub></td>
<td width="50%"><img src="assets/settings-wallpaper.jpg" alt="KURENAI Settings, Wallpaper page"><br><sub><b>Settings app</b>: 15 pages; every control can show the command it runs</sub></td>
</tr>
<tr>
<td width="50%"><img src="assets/notifications.jpg" alt="Notification popups over a terminal"><br><sub><b>Notifications</b>: critical stays until dismissed, normal and low time out</sub></td>
<td width="50%"><img src="assets/terminal-fastfetch.jpg" alt="kitty with fastfetch"><br><sub><b>Terminal</b>: kitty recoloured to match (fastfetch)</sub></td>
</tr>
<tr>
<td width="50%"><img src="assets/firefox.jpg" alt="Themed Firefox with a custom start page"><br><sub><b>Firefox</b> (opt-in): tab rail, start page, detached launcher card</sub></td>
<td width="50%"><img src="assets/pacsea.jpg" alt="Pacsea package browser"><br><sub><b>Pacsea</b> themed (one of the app colours)</sub></td>
</tr>
<tr>
<td colspan="2" align="center"><img src="assets/lazygit.jpg" alt="lazygit themed" width="50%"><br><sub><b>lazygit</b> themed</sub></td>
</tr>
</table>

<sub>Network names, IP addresses, locations and bookmark titles were removed from these screenshots before publishing. The wallpapers are other people's artwork and are **not** part of this repository.</sub>

---

## What you get

| Piece | What it does |
|---|---|
| **Bar** | KURENAI emblem, workspace dots that follow Hyprland (hover one for a picture of that workspace), one icon per open window in the centre, clock, tray, volume, Wi-Fi, battery, notification bell |
| **Workspace overview** | Every workspace as a small picture of the screen with its windows in place; search windows, jump to workspace 1 to 99. `SUPER + O` |
| **Quick settings** | Power profile (Saver / Balanced / Performance), output / input / brightness sliders, Wi-Fi and Bluetooth, Do Not Disturb, Keep awake, Night light, Wallpaper colours, Colour style, Settings. `SUPER + A` |
| **Notifications** | Popups, a history centre, Do Not Disturb. One shared state. `SUPER + N` |
| **Launcher** | **Apps** (with favourites), **Run** (commands, with history), **Prime** (NVIDIA GPU), **Walls** (wallpapers). Icons come from every installed icon theme, like Rofi. `SUPER + SPACE` |
| **Media, calendar, OSD** | An MPRIS panel, a month calendar, a pill for volume / brightness / mic |
| **Clipboard history** | `cliphist` front-end with pins and one-key wipe. `SUPER + V` |
| **System monitor** | Read-only CPU / memory / disk / temperature snapshot. `SUPER + I` |
| **Shortcuts page** | Every shortcut in your Hyprland config, searchable, and checked against what Hyprland says is bound. `SUPER + /` |
| **Power menu** | Lock, log out, reboot, shut down; the destructive ones need a second click. `SUPER + ESC`. Leaving closes your apps first, behind an ink-and-seal exit screen with Cancel ([docs/EXIT.md](docs/EXIT.md)) |
| **Lock screen** | A separate process with a crash supervisor, password and optional fingerprint |
| **Settings app** | 15 pages: Overview, Colours, App colours, Wallpaper, Launcher, Rofi, Bar and panels, Notifications, Clipboard, Keybinds, Startup and hooks, Lock screen, Display and input, Backup and restore, Logs and checks |
| **Wallpaper colours** | [matugen](https://github.com/InioX/matugen) recolours the shell, lock screen, Rofi and window borders from your wallpaper |
| **App colours** | kitty, GTK, Qt, btop, yazi, zathura, Neovim, Spicetify, Pacsea, lazygit, Firefox, the cursor and the exit screen can follow the same palette, each one only when you attach it |
| **Cursor** (optional) | The **Sumi** ink-brush cursor in **Xcursor and hyprcursor**, 21 shapes. It follows the wallpaper colours. `kurenai-ctl enable-cursor` |
| **Camera** (optional) | A small camera app in the KURENAI look: photo and video, Minimal and Pro modes, with a panel in the shell to use it and browse what it saved. Not installed unless you ask: `bash bin/kurenai-camera install` |
| **Glass** (optional, experimental) | Blur and edge light behind translucent panels, through the [hyprglass](https://github.com/hyprnux/hyprglass) plugin, with four designs to pick from: Shizuku, Kiri, Sumi, Urushi |

Everything optional degrades on its own: a missing tool hides or explains that one control instead of breaking the shell.

---

## Requirements

### Platform

- **Arch Linux** or an Arch-based distribution with `pacman`
- **Wayland**, with **Hyprland 0.55 or newer** (the Lua config format). Check with `hyprctl version`
- **Quickshell** (`qs --version`)
- A display manager or TTY login that starts Hyprland. SDDM was used here
- Another distro may work, but package names and paths were only checked on Arch

### Packages

Check any name first with `pacman -Si NAME`. If pacman says "not found", that package is not in your enabled repositories and
is probably in the AUR: read its PKGBUILD before building it.

**Required**

```bash
sudo pacman -S hyprland quickshell
```

**Strongly recommended** (fonts; without them the look falls back to defaults)

```bash
sudo pacman -S adwaita-fonts ttf-jetbrains-mono-nerd noto-fonts-cjk
```

**Services most desktops already run** (used directly by Quickshell): PipeWire + WirePlumber (audio), NetworkManager (Wi-Fi), BlueZ (Bluetooth), UPower (battery).

**Optional, grouped by what they unlock**

| Feature | Packages |
|---|---|
| Fallback launcher (**keep this**) | `rofi` |
| Wallpapers: set, and the Walls tab | `awww` |
| Wallpaper colours | `matugen` |
| Brightness, power profiles, night light | `brightnessctl`, `power-profiles-daemon`, `hyprsunset` |
| Clipboard history | `cliphist`, `wl-clipboard`, `xdg-utils` |
| Lock on idle, fingerprint | `hypridle`, `fprintd` |
| NVIDIA Prime tab (hybrid laptops) | `nvidia-prime` (provides `prime-run`) |
| Media keys, test notifications | `playerctl`, `libnotify` |
| Shortcuts in quick settings | `nm-connection-editor`, `pwvucontrol` or `pavucontrol`, `blueman` or `overskride` |
| The fallback exit screen (the KURENAI one needs nothing extra) | `hyprshutdown` |
| App colours (attach any of these) | `adw-gtk-theme`, `qt6ct` / `qt5ct`, `kitty`, `btop`, `yazi`, `zathura`, `neovim`, `spicetify`, `pacsea`, `lazygit`, `firefox` |
| Glass effects | the `hyprglass` plugin, built with `hyprpm` (see [Glass](#glass-optional-and-experimental)) |

`kurenai-ctl validate` checks all of the above, read-only, and prints `[ ok ]`, `[warn]`, `[FAIL]` or `[ -- ]` (optional tool not installed) for each.

---

## Install

`install.sh` is a terminal installer in the shell's own colours (charcoal, bone, vermilion). Run it as your normal user, never as root:
it installs into your home folder and asks for `sudo` only for the package install, with pacman's own prompt.

**1. Get it**

```bash
git clone https://github.com/<your-user>/Kurenai-Shell.git
cd Kurenai-Shell
```

**2. Run the installer**

```bash
bash install.sh
```

The first screen asks what you want:

| Choice | What it does |
|---|---|
| **Upgrade or repair** | Asks nothing. Backs up, refreshes KURENAI's files, checks your saved state files (launcher, history, palette, settings) and resets any that are not valid JSON (the broken copy is kept), runs the health check, restarts the shell only if it is running. If no KURENAI install is found it carries on as a new install |
| **New install** | Full, Minimal or Customize (below) |
| **Check my setup** | Read-only: the health check and the packages that are missing |
| **Remove KURENAI** | `kurenai-ctl rollback`, after asking. Files are moved aside, nothing is deleted |

**New install** shows the same review for every choice before anything happens: the exact packages (split into "in your repositories", "already installed" and "AUR"), the exact `sudo pacman -S --needed ...` command, the files that are copied, every line that is added to your config, and what is left alone. Then it asks once more. Nothing is installed or changed before you answer yes.

| Profile | What you get |
|---|---|
| **Full** | Everything: wallpaper colours, the Sumi cursor, live window pictures, all optional tools, app colours for the apps you have. NVIDIA and fingerprint packages only if this machine looks like it has that hardware. Glass is never part of it: it is offered at the very end, on its own, default no |
| **Minimal** | A small, quiet shell: required packages and the core services, Rofi, brightness, clipboard, media keys. **No glass, no cursor, no wallpaper colours, no live window pictures, reduced motion** (no fades or slides, Hyprland animations off). Everything can be switched on later in Settings |
| **Customize** | Start from Full or Minimal, then pick packages (required / recommended / optional, each with the reason it exists), what to switch on, which apps follow the shell colours, and any other packages of your own. Package names are checked against your repositories |

Packages that are in the AUR, not in your enabled repositories, are never built silently: after everything else you are asked once, with the exact `paru` or `yay` command, default no. `--yes` does not cover it.

**Options** (all optional; without them you get the menu):

| Flag | |
|---|---|
| `--upgrade`, `--full`, `--minimal`, `--custom`, `--check`, `--remove` | skip the first menu |
| `--dry-run` | show exactly what would happen and change nothing |
| `--yes`, `-y` | skip KURENAI's own confirmation (pacman still asks its own; AUR builds and glass are never covered) |
| `--no-packages` | never run a package manager, only copy files |
| `--plain` | numbered prompts instead of the full-screen view (also used automatically without a terminal or in a window smaller than 60x18) |
| `--list-packages` | every package the installer knows, with its status on this machine |
| `--no-restart` | (upgrade) leave a running shell as it is |
| `--help` | all of this |

Colour: `NO_COLOR=1` turns it off; true-colour terminals get the exact palette, others the nearest 256 colours.

**3. Check it**

```bash
kurenai-ctl validate        # put ~/.local/bin on your PATH if this is "not found"
kurenai-ctl debug           # the shell in the foreground with live logs; Ctrl+C quits
```

**4. The lock screen is always last, and has its own safe order.** The installer never switches it on. Open a second TTY first (`Ctrl+Alt+F3`) and read
[docs/LOCK-SCREEN.md](docs/LOCK-SCREEN.md). The short version: `lock-preview`, `enable-lock`, `lock-start`, then `lock`.

**Prefer to do it by hand?** `bash installer/deploy.sh` copies the files (backup first) and switches nothing on. The switch-on commands are
`kurenai-ctl enable`, `binds-check`, `enable-binds`, `notif-takeover`, `start`, `enable-autostart`; see the
[full manual](docs/MANUAL.md#3-first-time-install).

### Updating

`bash install.sh` and pick **Upgrade or repair** (or `bash install.sh --upgrade`). It is safe to re-run. Files you edited are kept or moved aside (never deleted); see the table in the [manual](docs/MANUAL.md#4-updating).

```bash
git pull && bash install.sh --upgrade
```

### Undo

| To undo | Run |
|---|---|
| Everything at once: stops the lock screen, hands notifications back, removes every marked line KURENAI added to your Hyprland config, moves its files aside (your Rofi, backups and own files stay) | `kurenai-ctl rollback` |
| Notifications back to the old daemon | `kurenai-ctl notif-restore` |
| Wallpaper colours | `kurenai-ctl theme off` |
| One app colour | `kurenai-ctl theme extra NAME off` |
| Glass | `kurenai-ctl disable-glass` |

Backups of `~/.config/hypr` and `~/.config/quickshell` live in `~/.local/share/kurenai/backups/`.

---

## Daily use

| Keys | Does |
|---|---|
| `SUPER + SPACE` | Launcher (falls back to Rofi if the shell is not running) |
| `SUPER + ALT + SPACE` | Rofi directly, with the KURENAI theme |
| `SUPER + SHIFT + R` / `P` / `W` | Launcher on the **Run** / **Prime** / **Walls** tab |
| `SUPER + A` | Quick settings |
| `SUPER + N` / `SUPER + SHIFT + N` | Notification centre / Do Not Disturb |
| `SUPER + C` | Calendar |
| `SUPER + SHIFT + M` | Media panel |
| `SUPER + V` | Clipboard history |
| `SUPER + I` | System monitor |
| `SUPER + O` | Workspace overview (search, live previews, jump to 1 to 99) |
| `SUPER + /` | **Keyboard shortcuts** (the live list of everything bound) |
| `SUPER + L` | Lock |
| `SUPER + ESC` | Power menu |

Every panel closes with `Esc` or a click outside. The full key tables and the IPC commands (`qs -c kurenai ipc call ...`) are in the [manual](docs/MANUAL.md#5-using-it-shortcuts-and-ipc).
Bound to a key you do not like? Edit `~/.config/hypr/kurenai-binds.lua` or use the **Keybinds** page in Settings.

---

## Make it yours

| To change | How |
|---|---|
| Almost anything, with buttons | open **KURENAI Settings** from the launcher (or run `kurenai-settings`) |
| Colours that follow the wallpaper | quick settings tile **Wallpaper colours**, or `kurenai-ctl theme on` ([docs/THEME.md](docs/THEME.md)) |
| Colours in your apps | `kurenai-ctl theme extras` lists them; `kurenai-ctl theme extra kitty on` attaches one and prints exactly what it changes |
| Firefox | `kurenai-ctl theme extra firefox on` ([docs/FIREFOX.md](docs/FIREFOX.md)) |
| Fonts, sizes, radii, animation speed | `~/.config/quickshell/kurenai/Theme.qml` |
| Behaviour (OSDs, docking, limits, wallpaper folders) | `~/.config/quickshell/kurenai/Config.qml` |
| Window borders, gaps, rounding, dimming, animations | `~/.config/hypr/kurenai.lua` ([docs/LOOK-AND-MOTION.md](docs/LOOK-AND-MOTION.md)) |

Quickshell reloads QML when you save, so most edits show up straight away. The palette is vermilion `#F04436`, charcoal `#242424`, bone `#F4E8BE`, with teal and rose as quiet secondaries.

---

## Workspaces: overview, hover preview, window icons

<!-- Add a screenshot here once you have one:
<p align="center"><img src="assets/workspaces-overview.jpg" alt="The workspace overview: four screens per row, the search box on top" width="100%"></p>
Save it as assets/workspaces-overview.jpg, then delete the comment markers around this line. -->

Three small pieces that answer "what is where?" without leaving the bar:

| Piece | What it does |
|---|---|
| **Overview** (`SUPER + O`) | Every workspace as a small copy of the screen, each window drawn where it really is. Windows on the workspace you are on are live video; the others show a still picture, or their icon and title if Hyprland will not hand one over. **Type** to search windows by app or title (matches stay lit, the rest fade); **type 1 to 99** to jump to a workspace, like a number picker; arrows, `Tab`, `Enter`, `Esc`; click a window to focus it or a screen to go there |
| **Hover preview** | Rest the pointer on a workspace dot for 0.3 s and a picture of that workspace appears under it; the next dot swaps it; click a window in it to focus it. Middle-click a dot opens the overview |
| **Window icons** | The bar centre shows one icon per window on this workspace: the one you are in is lit with a red rule, the others are faded. Hover one (0.25 s) or click it to switch; the pointer stays on the bar so you can sweep across them. `+N` opens the overview when there are many |

- **Settings** > Panels > Workspaces: hover switching and its delay, preview on or off, live video on or off, picture sizes, columns, and a switch to bring the window title back.
- **Panels no longer undo a workspace switch.** Hyprland refuses to focus a window while a panel holds the keyboard and then pulls you back when it closes; a small guard in the shell handles that for every panel.
- **Checked** in a sandbox against a stand-in for Hyprland's IPC, and reported working on the author's machine after the latest fixes ("everything works as expected"; the author's log showed no capture or QML errors). Pictures of windows on other workspaces depend on Hyprland handing them over, so those may show an icon tile. Details and limits: [docs/WORKSPACES.md](docs/WORKSPACES.md).

---

## Cursor (optional)

<p align="center"><img src="assets/cursor-sumi.jpg" alt="The Sumi cursor: all 21 shapes, four palette variants, real sizes" width="100%"></p>

**Sumi (墨)**: an ink-brush arrow, a thin bone edge so it reads on dark and light, and one small red hanko seal. Both formats live in one folder, `~/.local/share/icons/Kurenai`: **hyprcursor** (vector, sharp at any scale, used by Hyprland itself) and **Xcursor** (XWayland, GTK, Qt, Electron, Firefox).

```bash
kurenai-ctl enable-cursor            # or: enable-cursor 32   (size, default 24)
kurenai-ctl cursor-status            # read-only check
kurenai-ctl disable-cursor           # undo
```

- **Follows the shell theme.** Body, edge and seal take the shell's `bg`, `text` and `accent` colours, so a new wallpaper recolours the cursor too (rebuilt in a few seconds; windows that are already open keep the old one until restarted). `theme accent vermilion` keeps the seal red.
- **Opt-in.** One marked line in `hyprland.lua` (backup first). A folder called `Kurenai` that is not ours is never touched. Recolouring needs `rsvg-convert` + `xcursorgen` (Xcursor) and/or `hyprcursor-util` (hyprcursor); without them you still get the default colours.
- **By hand.** Step-by-step for Xcursor and for hyprcursor, GTK, Qt and Flatpak notes, and how to rebuild it from the SVGs: [docs/CURSOR.md](docs/CURSOR.md).
- **Checked** in a sandbox: both formats load in the real libXcursor and libhyprcursor (all 36 Hyprland shape names resolve), the hook is accepted by a real Hyprland 0.57. **Not** run on a live desktop session yet.

---

## Camera (optional)

A small camera app in the KURENAI look, with its own Quickshell config: photo and video, a **Minimal** mode and a **Pro** mode (exposure, white balance and colour sliders through `v4l2-ctl`), a photo review, and wallpaper colours. The **Camera** tile in quick settings opens a panel that launches it, takes photos and videos while it is open, and shows the saved files (copy, drag out, trash). Nothing installs the app for you.

```bash
bash bin/kurenai-camera install   # from this folder: the app, the launcher and a Rofi entry
kurenai-camera                    # open it
kurenai-camera status             # what is missing
kurenai-camera uninstall          # moves the app aside; photos, videos and settings stay
```

It needs `qt6-multimedia` + `qt6-multimedia-ffmpeg`, `v4l-utils`, `ffmpeg` and `libjpeg-turbo` (`wl-clipboard` for Copy), and a 720p camera. Your camera's own settings are saved when it opens and put back when it closes. Details: [docs/CAMERA.md](docs/CAMERA.md). Reported working on one Arch laptop; other cameras are untested.

---

## Glass (optional, and experimental)

Blur, a thin edge light and grain behind translucent panels, through the [hyprglass](https://github.com/hyprnux/hyprglass) plugin.
It is **off by default** and the shell looks complete without it.

```bash
hyprpm add https://github.com/hyprnux/hyprglass && hyprpm enable hyprglass     # once, as your user
kurenai-ctl enable-glass          # loads it after Hyprland is ready, with a safety net
kurenai-ctl glass-status          # the one-stop report
kurenai-conf set glassOpacity 72  # how see-through the panels are (100 = solid)
```

> [!WARNING]
> The first version of the glass module loaded the plugin while Hyprland was still reading its config, and on the author's machine
> that froze the whole system. The current version loads it afterwards and, if a start with glass does not survive 30 seconds,
> **switches glass off by itself on the next start**. `kurenai-ctl glass-reset` turns it back on. The plugin itself has not been run by the
> assistant that wrote this module (there is no GPU in its sandbox). Read [docs/GLASS.md](docs/GLASS.md) first, which also has the
> recovery steps from a TTY if your session ever hangs.

Four optional designs come with it (liquid glass, frosted glassmorphism, smoked ink, red lacquer). Nothing changes until you pick one in `kurenai-glass.lua`:

![The four glass designs, rendered on a stand-in scene (not a screenshot of Hyprland)](docs/img/glass-designs-sheet.jpg)

See [Designs in docs/GLASS.md](docs/GLASS.md#designs-shizuku-kiri-sumi-urushi).

---

## Your data and privacy

- **No network code, no telemetry, no remote assets.** Nothing here phones home.
- **No `sudo`** anywhere in the shell or its scripts. Wi-Fi passwords are never typed into, stored by or passed through it.
- Notification and clipboard text is shown as plain text and never interpreted as code.
- Clipboard history is kept locally in `~/.cache/cliphist` (mode 600) for 30 days, can be paused in its panel, and `kurenai-ctl clip-wipe` deletes it.
- The Run tab remembers the last 50 commands (`~/.local/share/kurenai/runhistory.json`, mode 600). A command that starts with a space is never saved.
- The lock screen log holds states and counts only, never passwords.

The full table is in the [manual](docs/MANUAL.md#7-your-data-and-privacy).

---

## What is tested and what is not

Claims here are kept honest on purpose.

**Seen working on the author's own machine** (the screenshots above): the bar, quick settings, all four launcher tabs, the shortcuts page, the lock screen, the Settings app, notification popups, themed kitty / Pacsea / lazygit, the Firefox theme, and the workspace overview, hover preview and window icons (as reported by the author after the last round of fixes).

**Checked by the assistant in a sandbox (not on a real desktop):** shell and QML syntax, the settings and config tooling in a throwaway home directory, matugen output over 720 generated palettes with contrast checks, the Settings app in an offscreen Qt rig, and a real Quickshell 0.3.2 running under a headless compositor.
Hyprland itself was built and the Lua config validated with `--verify-config`, but a compositor cannot open a screen in that sandbox.

**Not verified at all:** multi-monitor and fractional scaling, fingerprint unlock, idle locking through `hypridle`, the hyprglass plugin itself, and any optional tool you have not installed.

If something misbehaves, start with `kurenai-ctl validate`, then [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

---

## Documentation

| Page | About |
|---|---|
| [MANUAL](docs/MANUAL.md) | the complete reference this page summarises: every package, file location, shortcut, IPC call and rollback path |
| [SETTINGS](docs/SETTINGS.md) | the 15-page Settings app |
| [LAUNCHER](docs/LAUNCHER.md) | Apps, Run, Prime and Walls |
| [THEME](docs/THEME.md) | wallpaper colours and app colours |
| [FIREFOX](docs/FIREFOX.md) | the Firefox theme |
| [LOCK-SCREEN](docs/LOCK-SCREEN.md) | how the lock works, and how to get out if it misbehaves |
| [PANELS](docs/PANELS.md) · [CLIPBOARD-AND-SYSMON](docs/CLIPBOARD-AND-SYSMON.md) · [SHORTCUTS-PAGE](docs/SHORTCUTS-PAGE.md) · [WORKSPACES](docs/WORKSPACES.md) | the individual panels |
| [CURSOR](docs/CURSOR.md) | the Sumi cursor: quick way, by hand (Xcursor and hyprcursor), follows the theme |
| [EXIT](docs/EXIT.md) | leaving: the exit screen, `kurenai-session`, the black-screen option |
| [FASTFETCH](docs/FASTFETCH.md) | the fastfetch look (Kasane boxes), the text-art logo, `kurenai-fastfetch`, undo |
| [GRUB](docs/GRUB.md) | the boot-menu theme, `kurenai-grub`, icons, undo |
| [Plymouth](docs/PLYMOUTH.md) | Tech A rings with the LUKS prompt as a pill, colours that follow your wallpaper (`sync-colors`), `kurenai-plymouth`, undo |
| [LOOK-AND-MOTION](docs/LOOK-AND-MOTION.md) | the Hyprland window look and animations: what they are, why, the knobs |
| [GLASS](docs/GLASS.md) | the optional hyprglass module |
| [CAMERA](docs/CAMERA.md) | the optional camera app |
| [TROUBLESHOOTING](docs/TROUBLESHOOTING.md) | symptoms and fixes |
| [CHANGELOG](docs/CHANGELOG.md) | what changed, newest first |

---

## Credits and licence

- **Made with the help of artificial intelligence.** Written together with [Claude](https://claude.ai) (Anthropic). A person chose the look, ran it on their own machine and decided what stays.
- Built on [Hyprland](https://hyprland.org), [Quickshell](https://quickshell.org), [matugen](https://github.com/InioX/matugen), [hyprglass](https://github.com/hyprnux/hyprglass) and [Rofi](https://github.com/davatorium/rofi). The optional Firefox script layer uses [fx-autoconfig](https://github.com/MrOtherGuy/fx-autoconfig) (MPL-2.0), which you install yourself.
- Wallpapers shown in the screenshots belong to their artists and are not included.
- **Licence: [MIT](LICENSE).** Free to use, copy, modify and share, including commercially, as long as the licence notice stays with it. It covers this repository's code and docs only: the wallpapers in the screenshots are other people's artwork, and the tools KURENAI builds on keep their own licences.

<div align="center"><sub>紅 &nbsp;·&nbsp; 余波 &nbsp;·&nbsp; kept simple, kept reversible</sub></div>
