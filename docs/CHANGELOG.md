# Changelog

[Back to the README](../README.md)

Newest first. Only user-visible changes and fixes.

## Settings window focus, camera docs

- Fixed: running `kurenai-settings` while the window is open now focuses it.
- Docs: the Camera panel is now described in the README and PANELS.

## Camera: use the open app from the panel

- With the camera app open, the Camera panel has its shutter (photo, record, stop, cancel timer), Photo / Video and Show window.
- The app answers on a `camera` IPC target; `kurenai-camera control` is the command behind the buttons.
- Fixed: starting the camera a second time did not focus the open window with a Lua Hyprland config.
- Fixed: a program opened from the camera (a video player) could keep the single-instance lock after the app had quit.
- Update both parts: `bash install.sh`, or `bash bin/kurenai-camera install` for the app alone.

## Camera: drag files out of the gallery
- Drag a photo or video from the panel's gallery onto another window (yazi in kitty, a browser upload box) to copy it there. A selected tile drags the whole selection.
- Panels normally cover the whole screen to catch outside clicks, so a drop could not reach anything. While a file is being dragged, the Camera panel takes the pointer only over itself. Other panels are unchanged.
- Removed the yazi clipboard-plugin check and its warning: current yazi in kitty pastes with Ctrl+Shift+V by itself.
- The drag mechanism was tried on a real machine with a separate test script (window and panel). The gallery version of it has only run in a sandbox.

## Camera: pasting into yazi without a plugin
- Fixed: the gallery only recognised a yazi clipboard plugin in a folder called `clipboard.yazi`. Newer yazi has its own plugin of that name and warns about another one, and renaming it made the panel say it was missing. Any name your keymap uses now counts.
- New yazi (26.8.15+) in kitty (0.44.1+) needs no plugin: the panel now says to press **Ctrl+Shift+V** in yazi. Setup and the older way: docs/CAMERA.md, "Pasting into yazi".
- Checked in a sandbox only, with stand-ins for yazi and kitty. The built-in paste comes from reading yazi's source; it has not been run here.

## Camera: a gallery in the panel
- New: the **folder button** in the Camera panel shows the camera's photos and videos (newest first). Select with click and Ctrl+click, double-click to open.
- Actions: **Copy** (as files), **Copy path**, **Show in yazi**, **Delete** (to the trash, restorable). There is no Cut button on purpose: the clipboard cannot say "move", and yazi's clipboard plugin always copies.
- Copy and Show in yazi are built around the yazi file manager. Without yazi the panel says so; with yazi but without its clipboard plugin (or its paste key) it says what is missing. Setup: docs/CAMERA.md, "Pasting into yazi".
- Note: yazi is **not** part of the installer's Minimal or Full profile. Tick it under Customize, or `sudo pacman -S yazi`.
- New launcher subcommand `kurenai-camera gallery ...`, used by the panel. It never starts the camera and only touches files inside the camera's own folders. `bash install.sh` refreshes the launcher when the camera is installed; an older launcher makes the panel ask for an update.
- Checked in a sandbox only: the real panel files with a real folder list and the real launcher subcommand in a throwaway home (clipboard, trash, terminal and yazi were stand-ins), and the clipboard text decoded with the plugin's own parser. **Not run in Quickshell, on Hyprland, with a real clipboard or with a real yazi.**

## Camera: a tile and a panel in the shell
- New: a **Camera** tile in quick settings, to the right of Settings and App colours. It opens a small **Camera panel** in the same spot as quick settings, with one button, **Open camera**. The panel closes on Esc, on a click outside, with the close button, or when you press Open camera. It is also on the command line: `qs -c kurenai ipc call camera toggle|open|close`.
- Pressing Open camera while the camera is already open does not start a second one: the launcher focuses the window that is running (it uses `flock`, part of util-linux).
- If the camera app is not installed, Open camera shows a notification ("Camera is not installed", with the install command) instead of doing nothing. The camera is still optional: `bash bin/kurenai-camera install`.
- The shell never opens the camera device itself; the panel only starts the app.
- New: two icons in the theme (camera, folder). The theme copy inside the camera app is kept identical to the shell's; `bash install.sh` refreshes it when the camera is installed.
- Glass: the panel's layer name `kurenai-camera-panel` is in `hypr/kurenai-glass.lua` with the other panels. The installer keeps your own copy of that file and writes the new one next to it as `~/.config/hypr/kurenai-glass.lua.new`, so for an existing install add the name yourself, or the panel just has no glass (nothing else breaks). One safe, repeatable command (it makes a backup first and does nothing if the name is already there):
  `F=~/.config/hypr/kurenai-glass.lua; cp "$F" "$F.bak-camera"; grep -q kurenai-camera-panel "$F" || sed -i 's|"kurenai-notifications",|"kurenai-notifications", "kurenai-camera-panel",|' "$F"`
  Undo: `mv "$F.bak-camera" "$F"`. It is only needed if you use the glass plugin.
- Checked in a sandbox only: no QML syntax errors; the Lua file compiles; the real `CameraPanel.qml` was drawn offscreen docked and floating with the real theme and button files (the shell services were stand-ins); the close and Open camera buttons were clicked in that test; the launch command was run in a throwaway home folder for four cases (installed, installed but not on PATH, not installed with and without `notify-send`). **Not run in Quickshell or on Hyprland. The two new icons need a look on your screen: the sandbox has no icon font.**

## Camera: the logo menu
- New: click the 紅 logo in the camera and a floating menu opens under it with the app's own settings: Shoot (Timer, Low light, Mirror, Mic), Appearance (Grid, Histogram, Wallpaper colours), Library (open the photos or videos folder), Camera (the device, Reset camera settings) and Keys. It uses `FloatPanel`, so it is as tall as its content and scrolls only if the window is too short. Click the logo again, click outside the menu, or press Esc to close it. Esc closes the menu before it cancels a running timer.
- Moved: "Wallpaper colours" is now in the logo menu. It no longer sits in the Pro panel's Assist tab (which is why that tab is a little shorter).
- Library buttons run `gio open` on the photos or videos folder the launcher set up. If the app is started without the launcher, the menu says the folder is not known and does nothing.
- Checked in a sandbox only: no QML syntax errors; the real camera files were drawn offscreen at 1920x1080, 960x600 and 720x480 with the menu open; 15 mouse and key checks ran against the real QML at two window sizes (logo opens and closes, a click outside closes it without also pressing what was under it, Esc order, toggles keep the menu open, the viewer closes it). **Not run in Quickshell, not on a real camera, and `gio open` was only seen as the command that would run (nothing opened a file manager).**

## kurenai-ctl validate: two false warnings gone
- Fixed: `kurenai-ctl validate` always warned "brightness keys use -e4 -n2 but Config.qml has -e? -n?" and "wallpaper folder wallpaperDirs does not exist". Both were mistakes in the check, not in your setup: it looked for `brightnessExponent: 4` but Config.qml writes `_i("brightnessExponent", 4)`, and it took the setting's own name `wallpaperDirs` for a folder.
- Fixed in the same way: the checks for clipboard recording on/off and "history is deleted after N days" could never see a change you made, so they always reported "on" and "30". All four now read the value the shell really uses (your override in `settings.json`, else the default) through `kurenai-conf get`.
- A real brightness mismatch (keys and shell using different curves), a missing wallpaper folder, and recording turned off are still reported, now with the real values.
- Checked in a sandbox only: the old script reproduced both warnings in a throwaway home folder, the new one does not show them, and each real-problem case was tested there. **Not run on your machine.**

## Floating panels: no top line, and the Pro panel fits its content
- Changed: the thin vermilion line along the top edge of floating cards is gone, so Quick settings, notifications, the launcher, calendar, clipboard, media, power, shortcuts, system monitor and the workspace overview now float clean. It was one setting in `quickshell/kurenai/Surface.qml` (`accent`, default now `false`); a single card can bring it back with `accent: true`. The launcher's underline under the active tab is a different thing and stays.
- Changed: the camera's **Pro panel** is no longer a full-height column with empty space under the controls. It is a floating card centred on the right edge, exactly as tall as the open tab needs (Exposure, Colour and Assist are different heights), and it fades in as the quick-toggle rail fades out. Only when the window is too short to show a whole tab does it scroll; the tab row stays put and a thin bar shows where you are. It keeps clear of the top strip, and of the bottom buttons when the window is narrow.
- New: `quickshell/kurenai-camera/FloatPanel.qml`, the card behind that behaviour, so later camera panels (the logo menu) size and scroll the same way. The shell's popover panels (Quick settings, calendar, clipboard, media, power, shortcuts, system monitor) already size to their content, and Quick settings scrolls past its limit, so nothing else needed changing there.
- Changed: the Pro panel is 95% opaque (`CameraColors.sheet`) instead of fully solid. At 85%, the small grey hint text measured 3.8:1 over a white picture, below the 4.5:1 needed; at 95% it is 5.3:1.
- Checked in a sandbox only: the QML has no syntax error (`qmllint`); the real camera files were drawn offscreen with stand-ins for Quickshell and the camera (layout and colours only), with a realistic set of controls, at 1920x1080, 960x600 and 720x480; the panel's measured height, position, scrolling and whether it reaches the end of the list were read back as numbers; `Surface.qml` was drawn before and after next to each other. **Not run in Quickshell, not on a real camera, and the other shell panels were not drawn (only the one shared file they use).**

## Camera: new full-picture layout (first step)
- Changed: the camera picture now fills the window with floating controls over it: the 紅 logo (the word "Camera" is gone), a Photo / Video pill, a right rail with Timer, Low light, Mirror and Mic, and a **Pro** button. The shutter has a dark disc behind it so it stays visible on a bright picture. The window cannot be made smaller than 720 x 480.
- Changed: the Minimal / Pro switch is now the **Pro** button (and the **P** key). "Wallpaper colours" moved off the main screen to Pro mode's *Assist* tab; it is still saved in the same setting.
- New: a **Photos** button (**Last video** in Video mode) next to the shutter, the same as tapping the last-shot picture.
- Checked in a sandbox only: the QML has no syntax error (`qmllint`), and the real layout was drawn offscreen with the Quickshell and camera parts replaced by stand-ins (layout and colours only; contrast of the new floating text measured at 7.9:1 over a white picture). **Not run in Quickshell, and not run on a real camera.**

## Rofi key moved to SUPER + ALT + SPACE
- Changed: the "Rofi directly" key is now `SUPER + ALT + SPACE` (it was `SUPER + SHIFT + SPACE`). `SUPER + SPACE` (the Quickshell launcher, which falls back to Rofi) is unchanged. README, MANUAL and the Settings key list show the new chord.
- Upgrade: `bash install.sh` replaces your `~/.config/hypr/kurenai-binds.lua` by itself only if it is byte-for-byte the previous release's file; if you edited it, it is kept and the new one is saved next to it as `kurenai-binds.lua.new`. Then `hyprctl reload`.
- If you had remapped the old chord (a line `SUPER + SHIFT + SPACE => ...` in `~/.config/kurenai/binds.conf`), that line no longer matches any bind and is ignored; remove it with `kurenai-conf binds reset 'SUPER + SHIFT + SPACE'` and set the new default's remap if you still want one.
- Checked in a sandbox only (the real Lua file run against a stub, `kurenai-conf binds list` in a throwaway home): exactly one chord changed and nothing else. **Not run on a real Hyprland.**

## Cursor links fixed again, one doc link
- Fixed: the 68 alias links in `cursor/dist/Kurenai/cursors/` were absolute paths into one person's Downloads folder again (the repo was updated from an unpacked archive, which does not keep links as links). They are plain relative names again (`alias -> dnd-link`), so a fresh clone and the installer's `cp -a` of that folder give no dead links. To update a clone without this happening, pull a git bundle (`git pull FILE.bundle HEAD`) instead of unpacking an archive over it.
- Fixed: the link to EXIT.md in TROUBLESHOOTING.md pointed at `docs/docs/EXIT.md`.
- Checked in a sandbox only: all 68 links resolve to real files in the same folder, and the installer's copy of the cursor theme has no dead links in a throwaway home folder. **Not run on a real Hyprland.**

## Camera is part of the repo now, and the cursor links are portable
- New: **the camera app** (optional). The app moved from `camera/` to `quickshell/kurenai-camera/` and its launcher from `camera/run.sh` to `bin/kurenai-camera`, which is where `kurenai-camera install` looks for them (before, it stopped with "run this from the KURENAI folder"). `docs/CAMERA.md` documents it.
- New: `bash install.sh` (upgrade) refreshes the camera if it is already installed and never installs it by itself; `kurenai-ctl rollback` uninstalls it (the app is moved aside, photos, videos and settings stay). Its packages are listed under "Camera (optional app)" in the installer's Customize screen.
- Fixed: the 68 alias links in `cursor/dist/Kurenai/cursors/` were stored as absolute paths into one person's Downloads folder, so a fresh clone had 68 dead links (the installer copies that folder with `cp -a`, which keeps a link exactly as it is). They are now relative (`alias -> dnd-link`), like the ones `kurenai-cursor-build` makes.
- Fixed: `kurenai-camera install` and `uninstall` made the backup folder name with two separate clock reads; if the second changed between them the old copy was not moved and the new one was copied into it. One clock read now.
- Checked in a sandbox only: syntax, the install, refresh and uninstall in a throwaway home folder, all 68 links resolve to real files. **Not run against a real camera, and not on a real Hyprland.**

## Glass: four designs (Shizuku, Kiri, Sumi, Urushi)
- New: `hypr/kurenai-glass-designs.lua` registers four hyprglass presets: **Shizuku** (liquid glass), **Kiri** (frosted glassmorphism), **Sumi** (smoked ink glass), **Urushi** (red lacquer). They only register: nothing changes until you pick one.
- New: two knobs at the top of `kurenai-glass.lua`, `WINDOW_PRESET` (default `nil`, so windows keep `clear`) and `PANEL_PRESET` (default `"kurenai-panel"`). With the defaults the config the plugin receives is the same as before.
- New: the installer and `kurenai-ctl` (backup list, syntax check, `glass-status`) know the new file. An edited `kurenai-glass.lua` is kept; the new one is saved as `.new`.
- New: `hypr/src/glass_designs.py` generates the Lua file; `docs/GLASS.md` has a Designs section with pictures, a best-for table and text-contrast numbers.
- Checked in a sandbox only: every key exists in the plugin's source, the Lua runs under a stub, the pictures come from the plugin's shaders in a headless browser over a stand-in scene. **Not run in a real Hyprland, not on a real wallpaper.** `PROFILE = "lite"` does not lighten these presets.

## Plymouth: the passphrase is a pill now, and it can match your wallpaper
- Changed: the passphrase prompt is no longer a box that copies the GRUB terminal. It is a pill (design C): the prompt line centred above a capsule input with the round 紅 seal, one dot per typed character, and the hint or error line under it. The ring animation is untouched.
- New: `kurenai-plymouth sync-colors` recolours the pill from your wallpaper palette (the matugen file the shell already uses; follows "keep my vermilion accent"), with `--dry-run`, `--reset` and `--from FILE`. Plymouth cannot read matugen at boot, so the colours are baked in and it needs root plus an initramfs rebuild; it does nothing when nothing changed, saves the old files first and rolls back if `mkinitcpio` fails. Never automatic.
- New: a contrast floor (text 7:1, hint and error 4.5:1, outline and dots 3:1) so a pale wallpaper cannot make the prompt unreadable.
- Fixed (found by reading the old script, not reproduced): the typed text of a plain-text question was also kept in the list of box sprites, so after a backspace the old, longer text could stay drawn behind the new one. It is now a single sprite that is replaced.
- `plymouth/src/boxgen.py` draws the five small images with the standard library only (no Pillow, no fonts); `build.py` now just calls it.
- Checked in the real Plymouth script engine (virtual display, keystrokes sent) and in a fake root (28 + 30 checks); **not run in a real initramfs or boot, and not with matugen itself.** See docs/PLYMOUTH.md.

## fastfetch: Kasane
- New: `fastfetch/`, the fastfetch look "Kasane". One rounded box per section in its own colour (System vermilion, Desktop teal, Hardware amber, Network rose), each with the section name and its kanji as a slim pill set into the top edge. Same rows, order and Nerd Font icons as a standard fastfetch setup; plain numbers for memory and battery (no bars).
- New: the Arch logo is real text now (braille characters, 62x32 cells) with four colours, instead of an image. The closed eye, the small left eye and the open smile are hand-drawn on the dot grid, because the automatic downscale lost them.
- New: `fastfetch/kurenai-fastfetch` (`status`, `install`, `uninstall`), and an optional "fastfetch look" step in the installer (off in Minimal and Full unless you tick it). Your own `config.jsonc` is saved first and `uninstall` puts it back.
- Fixed while building it: newer fastfetch renamed the bar settings (`char.elapsed`, `char.total`, `border.left`, `border.right`), and the first config used the old names; the Packages row was missing; the installer step did not exist and the standalone script now verifies every copy and says where it put the files.
- The public-IP row is left out on purpose (it makes a web request); the local IP stays.
- Checked: the config parses, every key was looked up in fastfetch's own source code, the deploy and install/uninstall run in a fake home. **Not run through a real fastfetch.** See docs/FASTFETCH.md.

## Plymouth: the passphrase prompt in a black box
- New: `plymouth/`, theme `kurenai_tech`: the Tech A ring animation, and when the disk asks for its LUKS passphrase the prompt appears in a box that matches the GRUB terminal box (near-black panel, hairline, vermilion edge, 紅 seal, one dot per typed character, error line on a wrong passphrase).
- New: `plymouth/kurenai-plymouth` (`status`, `install`, `uninstall`). Takes the ring frames from your own installed tech_a, saves your initramfs images, rebuilds with `mkinitcpio -P`, and rolls back on any failure. Never edits `mkinitcpio.conf`.
- Checked in the real Plymouth script engine (virtual display) and in a fake root (28 checks); **not run in a real initramfs or boot.** See docs/PLYMOUTH.md.

## GRUB theme (Hanko)
- New: `grub/`, a 1920x1080 GRUB theme in the shell palette: ink panel, vermilion selector, cream text, six visible rows with scrolling, a draining countdown bar, original icons for Arch, linux-lts, Advanced, UEFI and Morph Recovery.
- New: `grub/kurenai-grub` (`status`, `install`, `uninstall`, `classes`, `auto`). Backs up first, checks the new `grub.cfg` with `grub-script-check`, restores on any failure, and `uninstall` puts `/etc/default/grub` back byte for byte.
- `kurenai-grub classes` gives the Advanced submenu, the UEFI entry and the lts/base kernel entries their own icon class; `auto on` re-applies it whenever `grub.cfg` is regenerated.
- Checked in real GRUB 2.12 under QEMU/OVMF and in a fake root; **not run on a real machine.** See docs/GRUB.md.

## Glass: `kurenai-ctl glass-now`, and a clearer warning when the safety net has glass off
- New: **`kurenai-ctl glass-now`** loads the plugin in the running session (if it is not loaded) and then re-reads your config, which is the part a bare `hyprpm reload` does not do. Without that second step the plugin runs on its own defaults and the KURENAI settings (the tint, and the glass on the bar and panels) are not applied. It refuses, with the reason, if the glass hook is off or the safety net has glass switched off.
- `kurenai-ctl glass-status` now says so when the plugin is loaded but the safety net has glass OFF (windows then get the plugin defaults and the shell gets none).
- Checked in a sandbox with a stand-in `hyprctl` and `hyprpm` (15 checks). **Not run against a real Hyprland.**

## The exit screen is now the shell's own: ink wash, seal, Cancel
- New: when you log out, restart or shut down, the shell draws the exit screen itself (a calm ink wash, the vermilion seal 紅, one line such as "Closing Firefox · 2 apps left", a hairline progress bar and a chip per app that is struck through as it closes). **Cancel** and `Esc` leave it; **Force quit** appears after 8 seconds and asks twice. Only real apps are listed (not the bar, the wallpaper daemon or the idle daemon, which hyprshutdown's list includes). Preview it any time: `kurenai-session test`.
- When an app is asking you something (a "save changes?" window), the wash steps aside to a small card at the bottom of the screen that is the only part taking clicks, so you can answer the app. The new window is never closed for you.
- New helper **`kurenai-exit`** (installed to `~/.local/bin`) does the closing and prints what it is doing; the screen only draws it. It never takes silence from Hyprland for "everything is closed", and if the shell is restarted mid-exit it stops without powering anything off. Restart and shut down run `systemctl` inside your session as before, no root.
- `kurenai-session` now tries the shell's screen first, then `hyprshutdown`, then the plain commands. New setting **Exit screen** (`exitScreen`: `kurenai` or `hyprshutdown`). The hyprtoolkit colour is now described as what it is: the colours of the fallback screen.
- Needs `bash install.sh --upgrade`, then `kurenai-ctl restart`.
- Checked in a sandbox with stand-in programs: the helper (57 checks) and the session hand-over (56), and the screen was parsed and rendered offscreen in every state with stand-in Quickshell modules (this caught a function name QML does not allow). **Not run in a real Quickshell and Hyprland**, and no real restart or shut down was done: see docs/EXIT.md "What was checked", and log out before you restart the first time.

## Leaving gracefully: an exit screen, and restart / shut down that wait for your apps
- New: **`kurenai-session`** (`logout`, `reboot`, `poweroff`, `test`, `status`). The power menu now calls it. With [`hyprshutdown`](https://github.com/hyprwm/hyprshutdown) installed it closes your apps first and waits, showing an exit screen (what is still open, **Cancel**, **Force quit**), then leaves Hyprland and, for restart and shut down, runs `systemctl reboot` / `poweroff`. Before, restart and shut down were a bare `systemctl` that left apps to be killed.
- Fallback, always: no `hyprshutdown`, not inside Hyprland, `hyprshutdown -h` failing, or it failing to start gives the old behaviour (Hyprland exit / `systemctl reboot` / `systemctl poweroff`). A second click while the screen is up does nothing.
- New app colour **hyprtoolkit** ("Exit screen" in Settings, App colours; `kurenai-ctl theme extra hyprtoolkit on`): the exit screen in the shell's ink and vermilion (follows wallpaper colours), the shell's corner radii and font and a larger title. One managed `source =` block at the end of `~/.config/hypr/hyprtoolkit.conf` (created if you have none; yours stays byte for byte on `off`). The Full install profile switches it on when `hyprshutdown` is installed.
- New settings: **Close apps first on exit** (`gracefulExit`, on) and **Console after exit** (`exitVt`, off; `hyprshutdown --vt N` for the black screen some NVIDIA + SDDM setups show after Hyprland exits; it only works with a passwordless sudo rule for `chvt` that you add yourself, and `kurenai-session` only ever checks for it with `sudo -n -l`).
- `hyprshutdown` prints a debug line for every step; that now goes to `~/.local/share/kurenai/exit.log` (kept to the last few hundred lines), not onto the terminal that started it. `kurenai-session status` names the file.
- Changed: the `hyprshutdown` package row in the installer says what it now does; `kurenai-ctl check` reports `kurenai-session`.
- Needs `bash install.sh --upgrade`, then restart the shell (`kurenai-ctl restart`).
- Checked in a sandbox with stand-in programs (56 checks: every action and fallback, the settings, the colour extra on and off against the real `kurenai-ctl`, the installer catalog and deploy). **Not run with a real `hyprshutdown`** and not against the real `hyprlang` parser; no real restart or shut down was done. See docs/EXIT.md "What was checked". New doc: [EXIT.md](EXIT.md).

## A new look and motion for Hyprland windows (`hypr/kurenai.lua`)
- Changed: **ink and seal.** Focused window = 2 px vermilion frame; other windows are **dimmed 8% instead of 96% opaque** (crisper text, and cheaper: no per-frame blending). Shadow is now a soft, slightly lowered, warm near-black (lighter on unfocused windows). Gaps 4 / 8, corner radius 10 and round corners are unchanged: they already sit on the shell's 4 px grid and panel radius.
- Changed: **motion rewritten.** Windows arrive on a spring (grow from 92%, under 1% overshoot) and re-tile on a no-overshoot spring; they close ease-in and quicker than they opened; focus, dim, shadow and frame colour fade (never move); workspaces slide 10% with a fade; the special workspace slides 12% vertically; the shell's layers fade in 180 ms and out 130 ms. New leaves set: `windowsIn`, `windowsOut`, `windowsMove`, `fadeIn`, `fadeOut`, `fadeSwitch`, `fadeShadow`, `fadeGlow`, `fadeDim`, `fadePopups`, `layersIn`, `layersOut`, `specialWorkspace`, `zoomFactor`.
- Changed: with **Reduce motion** off again after being on, a `hyprctl reload` now switches the animations back on (the file sets `animations.enabled = true` explicitly).
- New knobs at the top of the file: `DIM_INACTIVE`, `ROUNDING_POWER`, `LANTERN` (an optional faint vermilion glow inside the focused window, Hyprland 0.57's `decoration:glow`; off). `ENABLE_BLUR` and `FLOAT_ACCENT` are as before. Your layout, `allow_tearing` and `resize_on_border` are not touched.
- Springs are given both `damping` and the old spelling `dampening`, so Hyprland 0.55 / 0.56 and 0.57 each read the one they know.
- Left out on purpose: wobble, motion blur and the border-angle animation (GPU / battery cost; see the doc).
- Needs `bash install.sh --upgrade` (it replaces `hypr/kurenai.lua` and moves your copy aside: set any knobs you changed again), then `hyprctl reload`. New doc: [LOOK-AND-MOTION.md](LOOK-AND-MOTION.md).
- Checked in a sandbox with a stand-in for Hyprland's Lua API whose rules are read from the 0.57.2 source (40 checks); **not loaded by a real Hyprland**, so how it looks and feels is unseen. If `hyprctl configerrors` prints a line, report it.

## Workspace overview fixes: switching works, Esc stays put, smaller cards, hover switch
- Fixed: **the overview could not switch workspaces**, and **Esc after switching workspace with a panel open (quick settings, launcher, notifications, ...) took you back to the workspace you came from**. Cause, read from Hyprland 0.57's source: while a KURENAI panel holds the keyboard, Hyprland refuses to give keyboard focus to a window ("Refusing a keyboard focus to a window because of an exclusive ls"); the workspace still changes, but its idea of "the focused window" stays the old one, and when the panel goes away it re-focuses that old window. New `FocusGuard` in the shell: the overview now closes first and sends its "go to" a moment later; for every panel, if Hyprland puts you back on the workspace the panel was opened from, you are sent to the one you were on at close. It only watches for about half a second and never undoes a switch you make yourself.
- Fixed: **hovering the icons in the bar centre** now switches reliably, and the **pointer stays on the bar** (Hyprland's focus dispatch moves the pointer into the window it focuses, which made it jump away so you could not sweep over the icons; the shell now puts the pointer back). It also compared against an old copy of the window's state, so it could skip a switch; it asks for the current state now.
- Fixed: the "no recording context is ready" warnings. Window pictures are only requested while the overview or the preview is on screen (nothing is captured while they are closed), the extra one-shot call that caused the warning is gone, and a window whose capture Hyprland ended is tried again up to 3 times before its icon tile stays.
- Changed: **smaller cards.** The overview shows 4 screens per row at 250 px (was 3 at 360 px); the hover preview is 240 px (was 320). New settings `overviewCardWidth` and `previewWidth` (Settings > Panels > Workspaces).
- Fixed: a harmless search error ("Cannot read property of null") when typing in the overview.
- Checked in a sandbox with a stand-in for Hyprland's IPC that refuses window focus while a panel is up and pulls back to the old window when it goes (the old code failed 2 of those 5 checks, the new code passes all 5); not a real Hyprland session. Live window pictures for windows on other workspaces: still depends on Hyprland handing them over; if it does not, you see the app icon and title tile.

## Workspace overview, hover preview, and window icons in the bar
- New: **workspace overview** (`SUPER + O`, or `qs -c kurenai ipc call overview toggle`): every workspace as a small copy of the screen with its windows in place, live video for workspaces on screen. Type to search windows by app or title; type 1 to 99 to jump to a workspace (like your own `SUPER + H` picker); arrows / Tab / Enter / Esc; click a window or a screen.
- New: **hover preview** on the workspace dots: rest the pointer for 0.3 s and a picture of that workspace appears under the dot; the next dot swaps it at once; click a window in it to focus it. Middle-click a dot opens the overview.
- New: **window icons replace the title text in the bar centre**: one icon per window on the workspace, the one you are in lit, the others faded, hover (0.25 s) or click to switch, `+N` when there are many. Settings > Panels > Workspaces (`stripEnabled` off brings the title back).
- Heads-up: Hyprland moves the pointer into a window it focuses; the bar puts it back (see the fix above).
- Fixed: the bar's title text read "Desktop" straight after the shell started, until the first focus change (Quickshell only learns the active window from events); it now uses Hyprland's own focus history until then.
- New setting group `workspaces` (9 keys), the `overview` IPC target, one keybind line. No change to your `hyprland.lua`. Needs `kurenai-ctl restart` (and `bash install.sh` for the new files and the keybind).
- Checked in a sandbox against a stand-in for Hyprland's IPC (not a real Hyprland session; live video not testable there). Details: [WORKSPACES.md](WORKSPACES.md).

## The Sumi cursor (Xcursor and hyprcursor), and it follows the shell theme
- New: **Sumi (墨)**, a KURENAI cursor: ink-brush arrow, bone edge, red hanko seal. 21 shapes (arrow, link, text, help, progress, busy, copy, alias, no-drop, not-allowed, crosshair, move, grab, grabbing, four resize directions, vertical text, zoom in and out), drawn as SVG and built into **both** formats in one folder `~/.local/share/icons/Kurenai`: Xcursor (sizes 24 to 96, about 70 alias names for older toolkits, animated busy and progress) and hyprcursor (all 36 shape names Hyprland 0.57 asks for).
- New: `kurenai-ctl enable-cursor [SIZE]` / `disable-cursor` / `cursor-install` / `cursor-status`. `enable-cursor` installs the theme, attaches it to the app colours and adds ONE marked line to `hyprland.lua` (backup first) that loads `kurenai-cursor.lua` (sets `XCURSOR_*` and `HYPRCURSOR_*`, then `hyprctl setcursor` once Hyprland is ready). It lists any cursor settings of your own that it would run beside; `disable-cursor` puts the previous cursor back in the running session. Settings: the cursor switch is on **Startup and hooks**, the colour follow switch on **App colours**.
- New: **it follows the shell theme.** The cursor is now one of the app colours: body = `bg`, edge = `text`, seal and spinner = `accent`, thin glyph strokes = `accentText`; the same readability gate as the other app colours runs first (a failing palette changes nothing). `theme accent vermilion` keeps the seal red; `theme off` restores the built-in colours. `bin/kurenai-cursor-build` builds both formats from the SVGs and is the same script that produced the shipped theme. A format whose tool is missing (`rsvg-convert` + `xcursorgen` for Xcursor, `hyprcursor-util` for hyprcursor) keeps its previous build and `cursor-status` says so.
- Safety: only the folder `~/.local/share/icons/Kurenai` is ever replaced, only if it carries our marker, and only as a whole new copy swapped in; a folder of that name that is not ours is never touched and the hook is not added.
- New doc: [CURSOR.md](CURSOR.md) (quick way, by hand for Xcursor and for hyprcursor, GTK / Qt / Flatpak notes, rebuilding from the SVGs, what was tested). The repo README has a cursor showcase.
- Needs `bash install.sh` (adds `kurenai-cursor.lua`, `~/.local/bin/kurenai-cursor-build`, the extras and the shipped theme under `~/.local/share/kurenai/cursor/`; nothing outside the KURENAI folders changes until you run `enable-cursor` or `cursor-install`).
- Checked in a sandbox: Xcursor read back with the real libXcursor (89 names x 5 sizes, hotspots, 10-frame animations); hyprcursor loaded with libhyprcursor 0.1.13 (all 36 Hyprland names and the legacy names, 0 missing); 62 `kurenai-ctl` checks in a throwaway home (build, recolour from a palette, pinned accent, unreadable palette refused, theme off, enable and disable, foreign folder untouched, missing tools); the module accepted by a real Hyprland 0.57 `--verify-config`. Not checked: a live session (no compositor could start in the sandbox, so the start-up step and a live `hyprctl setcursor` were not executed), GTK / Qt / Electron / Flatpak behaviour, real wallpapers through matugen, and the Arch package that ships `hyprcursor-util`.

## Launcher icons that Rofi shows but the launcher did not
- **Fixed:** some launcher rows (Qt Settings, PulseAudio Volume Control, Advanced Network Configuration, KURENAI Settings ...) showed Qt's magenta/black "missing icon" squares although Rofi showed their icons. Quickshell looks an icon up in one Qt theme only; an icon that only another theme ships was never found. Reproduced in a real Quickshell 0.3.2: the same names rendered once the theme that has them was searched, and the log had `Could not load icon "..."` for each.
- New: `IconResolver.qml` asks Qt first (nothing changes for icons that already worked), then the new helper `kurenai-icons`, which searches every installed icon theme (your Rofi `icon-theme` first, then qt6ct/qt5ct, GTK, Adwaita, hicolor, the rest, `/usr/share/pixmaps`) and follows `Inherits=`. An icon nothing has now shows the rose letter tile, not the checkerboard. Notification popups use the same lookup.
- New: `kurenai-ctl icons-check` (themes searched, icons nothing has, who wants them) and `kurenai-ctl icons-find NAME...`; `validate` notes whether the helper is installed. New setting **Icon theme** (`iconTheme`, Launcher page in Settings): a theme to try first; empty = detect.
- Needs `bash install.sh` (it installs `~/.local/bin/kurenai-icons`) and `kurenai-ctl restart`. Without the helper the launcher still works and shows letter tiles where it used to show squares.
- Checked: `kurenai-icons` against a synthetic theme tree (21 checks: theme order, `Inherits=`, size choice, pixmaps, symlinks, dangling links, hostile names treated as data, read-only); the real launcher in Quickshell 0.3.2 before and after with desktop entries whose icons only Adwaita has (checkerboard before, real icons after, 0 `Could not load icon` warnings); existing suites unchanged. Not checked: your icon themes, and which theme Qt uses for your shell (that part is inferred: it explains why only some icons failed).

## Fixes and additions after the first Settings release
- Fixed: **KURENAI Settings did not open from Rofi** ("Failed to execute: 'kurenai-settings' ... No such file or directory"). The application entry said `Exec=kurenai-settings`; Rofi starts entries without `~/.local/bin` on its PATH. The entry now holds the absolute path and is written by `kurenai-ctl desktop-entry install` (the installer runs it). `validate` flags a relative entry. On an installed system: `kurenai-ctl desktop-entry install`.
- Fixed: **`kurenai-hypr.lua` "is not installed"** when running `kurenai-ctl enable-hypr`. That file is generated by `kurenai-hypr apply`, so it did not exist before the first apply. The installer now puts a comment-only placeholder there (never over an existing file) and `enable-hypr` creates it itself if missing; the placeholder changes nothing until you apply.
- New: a **Settings** tile in the quick settings panel (next to App colours). It opens the window even if `~/.local/bin` is not on the shell's PATH.
- Fixed (root cause, found by running the shell in a real Quickshell 0.3.2 built from your source, under a headless Wayland compositor): **notification popups never appeared** even though the shell received the notification (the bell counted it). The popup window was only made visible "when its own list has items", but a hidden window never builds its list, so it could never become visible. It is now shown when the notification store has popups, and the cards sit in a Column (the old ListView stacked new cards on top of each other). Checked: normal, low and critical popups stack top-right under the bar, low and normal time out, critical stays.
- New (safety net, separate from the fix above): the shell can also tell when another program (mako, dunst, swaync) owns the notification service. The shell now checks who owns it and shows a banner in the notification centre with a one-click "Show notifications here instead" (stops that daemon, restarts the shell; undo `kurenai-ctl notif-restore`). New `kurenai-ctl notif-test` sends a low, normal and critical notification and says who owns the service; `notif-status` also lists D-Bus auto-start files; the Settings Notifications page has a "Send test notifications" button. Not run in a real Quickshell: if popups still do not appear with the banner absent, send me the output of `kurenai-ctl notif-test` and `kurenai-ctl logs`.
- New app colours: **pacsea** and **lazygit** (`kurenai-ctl theme extra pacsea on`, `... lazygit on`; also in Settings > App colours). Checked against their documentation and in a throwaway home with stand-in programs; not run in the real apps.

## Glass, second version: fixes a freeze
- **Fixed:** the first `kurenai-glass.lua` loaded the plugin (`hl.plugin.load`) while Hyprland was still reading its config. hyprglass documents that route as able to stop Hyprland from finishing its start, and on a real machine it froze the system. The module now loads the plugin AFTER Hyprland is ready, from the `hyprland.start` event, through the new `kurenai-glass-start` (it does what `hyprpm reload -n` does by hand, then re-reads the config). The old route stays as `LOADER = "config"`, opt-in.
- New: a safety net. If a start with glass does not reach 30 s, the next start switches glass off by itself (`glass.disabled`), notifies you, and `kurenai-ctl glass-reset` turns it back on. `kurenai-ctl glass-status` now shows loader mode, safety state, the start log and `hyprpm list`.
- `install.sh` REPLACES the first version of `kurenai-glass.lua` (it has no `LOADER` line), keeps your old copy in the backup folder and carries over `PROFILE = "lite"`.
- Not verified: the plugin itself (no GPU here), and that loading during the config read is the cause on your machine (inferred from the plugin's docs and from `hyprpm reload` working). See [docs/GLASS.md](GLASS.md).

## Glass (hyprglass plugin), optional
- New: `kurenai-glass.lua` + `kurenai-ctl enable-glass` / `disable-glass` / `glass-status`. One marked line in `hyprland.lua` LOADS the plugin at every login (from where hyprpm built it) and applies KURENAI's glass settings (your clear/contrasted presets kept, a new `kurenai-panel` preset, the shell's layers by exact name, `PROFILE = "lite"` for a lighter GPU load). Why the plugin did not start by itself before, and how to set it up: [docs/GLASS.md](GLASS.md).
- New setting `glassOpacity` (Bar and panels, default 100 = unchanged): below 100 the bar and panels become translucent so glass shows through. The bar background moved from the window colour to a rectangle, because a window decides whether it has an alpha channel when it is created, before the settings file is read.
- Checked: option names against the plugin's source, the module in the real Hyprland 0.57.0 Lua engine (`--verify-config`), hook/status/rollback in a throwaway home, the shell rendering translucent in a real Quickshell. **The plugin itself was not run** (no GPU here), so the look is untuned. See GLASS.md, "Verified, and not".

## KURENAI Settings (new)
- New: **KURENAI Settings**, an application in Rofi and the launcher that works with the shell stopped. Fifteen pages: Overview, Colours, App colours, Wallpaper (with a thumbnail picker), Launcher (favourites), Rofi, Bar and panels, Notifications, Clipboard, Keybinds (remap), Startup and hooks, Lock screen, Display and input (revert timer), Backup and restore, Logs. Ctrl+K search over every setting, a "changed" badge and Reset per setting, "Show command" on every control, an Output drawer. See [SETTINGS.md](SETTINGS.md).
- New: `kurenai-conf` (settings store, favourites, bind remaps, export/import), `kurenai-hypr` (monitors and input with an auto-revert), `kurenai-settings` (opens the window). `kurenai-ctl` gains `status --json`, `backups [--json]`, `wallpaper list|current|set`, `enable-hypr`/`disable-hypr`, and `conf`/`hypr`/`settings` shortcuts.
- Changed: the shell (`Config.qml`) and the lock screen read `~/.config/kurenai/settings.json` for the same values (46 shell settings, 9 lock settings); with no file every value is the old default. `kurenai-binds.lua` honours `~/.config/kurenai/binds.conf`; the launcher list now reloads when `launcher.json` changes.
- Changed: `lock-sync-theme` and `validate` also cover the settings window's copy of `Theme.qml`; `rollback` moves the settings config aside with the rest.
- Not run in real Quickshell or on a real desktop (see SETTINGS.md, "Verified, and not"). Known limit: the shell's Shortcuts page still lists default chords for remapped binds.

## Firefox theme, fourth version (after your third video: new tabs)
- Fixed: on a new tab the address bar was focused by Firefox and the launcher card opened over the start page, dimming it and showing the raw `moz-extension://` address. The card now opens only on results, while you type, or when you ask (Ctrl+L, Ctrl+K, Alt+D, a click on the pill; the script layer marks these). Esc or Ctrl+L closes it.
- Fixed: with the address bar hidden, a new tab no longer slides the toolbar down.
- Changed: with the script layer, `home on` also makes the start page the **new tab page** (straight from the file, no add-on). The New Tab Override add-on served a copy as an extension page, where inline scripts are blocked: the clock, date, tiles and petals did not appear. Remove or switch off that add-on.
- Run with real key presses in Firefox 160.0.1; the add-on's script blocking is inferred (not reproduced). Changed: `kurenai.css`, `kurenai.uc.js`, `kurenai-ctl` (`home on/off` writes `kurenai.newtab`), docs.

## Firefox theme, third version (after your second video)
- Fixed (root cause): the earlier card rules targeted names that do not exist in Firefox 160 (`#urlbar-background`, `#urlbar[breakout]`), so the card never widened. Everything is rewritten against the names that Firefox 160.0.1 really has.
- Changed: horizontal mode is **one row** (tab strip left, address pill right), as on the washi artboard; windows narrower than 920 px fall back to two rows.
- Changed: the address bar is **detached into a wide centred launcher card** over a dimmed page while focused (both modes, also when hidden), as on the makimono artboard.
- Changed: with the address bar hidden, Ctrl+L shows only the card; with it hidden in horizontal mode the tab strip takes the full row.
- Changed: start page matches the artboard more closely: six default tiles, key-hint line, larger warmer clock, red glow, deeper petals. Your `start-links.js` is never overwritten: delete it and run `theme extras apply` to get the new tiles.
- **Run in a real Firefox 160.0.1** (virtual display + Marionette + screenshots). Not reproduced: your Hyprland session, real profile and add-ons. Not built: makimono's mode chips and footer hints inside the card. See [FIREFOX.md](FIREFOX.md).

## Firefox theme, second version (after your screen recording)
- Fixed: the accent was Firefox's purple (focus ring on the address bar, buttons); the stylesheet now sets Firefox's accent variables and draws the address focus ring itself.
- Fixed: hiding the address bar now frees the space completely (overlay with a top-edge hover strip, no layout jump on reveal).
- Fixed: Firefox's launcher column is hidden in horizontal-tab mode; with the tabs hidden in vertical mode the script uses Firefox's own `sidebar.visibility` (`hide-sidebar`) and restores your value afterwards.
- Fixed: the floating address card is wider and centred; the selected-tab styling uses the current variable names.
- Fixed: the "Show and hide" menu ticks followed the real state (a stale tick stayed on "Hide address bar").
- Fixed: the start page is now one self-contained file (works as a New Tab Override), no scroll bar; `home on` prints a real `file:///...` address, not a bare path.
- **Not run in Firefox**: the second version is untested there; see the lists in [FIREFOX.md](FIREFOX.md). Changed: `kurenai.css`, `kurenai-content.css`, `kurenai.uc.js`, `start.css`, `kurenai-ctl`, docs.

## Firefox theme (first version)
- New, opt-in: `kurenai-ctl theme extra firefox on|off`. Stylesheet layer (tab rail or horizontal tabs, address pill and floating card, Firefox's own pages), optional local start page (`home on|off`), optional script layer (`script on|off`, needs the fx-autoconfig loader, which kurenai-ctl never installs). Profile found from `profiles.ini` or `--profile DIR`. See [FIREFOX.md](FIREFOX.md).
- **Not run in Firefox 160** (no Firefox in the sandbox): see the unverified list in FIREFOX.md. Install/undo/colours were run in a fake home.
- Changes to your files: one marked block at the top of `userChrome.css`/`userContent.css` and one in `user.js`, after a backup; `off` restores them byte for byte. Firefox keeps `toolkit.legacyUserProfileCustomizations.stylesheets` (and a home page set by `home on`) in `prefs.js` after `off`; FIREFOX.md says how to reset them.
- New: `extras/firefox/`, `docs/FIREFOX.md`. Changed: `kurenai-ctl` (`js` marker style, block-at-top helper, profile detection), `install.sh`, docs.

## App colours (previous package)
- New, opt-in per app: kitty, GTK 3/4, qt5ct/qt6ct, btop, yazi, zathura, Neovim and Spicetify follow the shell's colours. `kurenai-ctl theme extras` / `theme extra NAME on|off`, Quick Settings "App colours" tile (appears once an app is attached), `theme extras follow on|off`. See [THEME.md](THEME.md).
- The apps are filled from the same colours as the shell with a small built-in renderer (`extras/render.awk`), including a readability check, so they match exactly and also work while wallpaper colours are off (built-in KURENAI colours).
- Every change to a config of yours is one marked block or one setting, after a backup in `~/.local/share/kurenai/extras/backup/`; `off` removes exactly that.
- `kurenai.lua` sets `QT_QPA_PLATFORMTHEME=qt6ct` when the Qt extra is on and you have not set it yourself.
- Fixed: Quick Settings parsed config keys with an underscore wrongly (the new `extras_follow`).
- Fixed in the previous package: `shell.qml` lacked `import QtQuick` ("Non-existent attached object").
- New: `extras/`, `ThemeCtl.qml` fields, `QuickSettings.qml` tile. Changed: `kurenai-ctl`, `install.sh`, `kurenai.lua`.

## Wallpaper colours (previous package)
- New, off by default: the shell, launcher, Quick Settings, lock screen (glow, password pill, petals), Rofi theme and Hyprland borders follow the wallpaper, using **matugen**. `kurenai-ctl theme on|off|status|type|contrast|accent|reset`, Quick Settings tiles, `qs -c kurenai ipc call theme ...`. See [THEME.md](THEME.md).
- `Theme.qml` colours now come from `~/.local/share/kurenai/palette.json` when present, are checked for readability first, and fade between changes. Without the file nothing changes.
- The lock screen's remaining fixed vermilion/charcoal values now use the theme.
- `install.sh` adds the templates; `kurenai-ctl validate` has a "Wallpaper colours" section.
- Changed: `Theme.qml` (+ lock copy), `LockView.qml`, `Pattern.qml`, `Walls.qml`, `QuickSettings.qml`, `Ipc.qml`, `shell.qml`, `qmldir`, `kurenai.lua`, `install.sh`, `kurenai-ctl`. New: `ThemeCtl.qml`, `matugen/`, `hypr/kurenai-colors.lua`, `docs/THEME.md`.

## Launcher tabs + Rofi theme (previous package)
- The launcher has four tabs: **Apps** (as before), **Run** (type a command), **Prime** (apps through `prime-run`) and **Walls** (wallpaper switcher with lazy thumbnails, `awww img -t random`).
  `Tab` / `Ctrl+1..4` switch; `SUPER + SHIFT + R / P / W` open on a tab; IPC `launcher openTab|toggleTab <tab>`.
- New Rofi theme `rofi/kurenai.rasi`; the Rofi fallback uses it when installed. `kurenai-ctl rofi-theme` explains how to make it the default (it never edits your Rofi config).
- `kurenai-ctl validate` checks `prime-run`, `awww`, the wallpaper folder, the Rofi theme and the Run-history permissions; `reset-launcher` also clears Run history.
- `install.sh` updates `kurenai-binds.lua` automatically only if it is byte-for-byte the previous shipped file; otherwise it writes `kurenai-binds.lua.new`.
- The shortcuts page names the new keys.
- Changed files: `Launcher.qml` (now the tab host), `Apps.qml`, `Config.qml`, `UiState.qml`, `Ipc.qml`, `qmldir`, `BindParser.js`, `kurenai-binds.lua`, `install.sh`, `kurenai-ctl`.
  New: `LauncherList.qml`, `LauncherRun.qml`, `LauncherWalls.qml`, `Runner.qml`, `Walls.qml`, `rofi/kurenai.rasi`, `docs/LAUNCHER.md`.

## Documentation (previous package)
- Documentation consolidated: one README plus the pages in `docs/`. No code changes in this step.

## Meter fix
- **System monitor:** the battery bar now treats *empty* as the problem (teal above 30 %, amber at 30 % or less, vermilion at 15 % or less).
  Before, it used the same "fuller is worse" colours as CPU and memory, so a full battery showed red and a low one showed teal.
  Changed files: `MeterRow.qml` (new `lowIsBad` property), `SysMonPanel.qml`.

## 4b.1 + 4a.6
- Keyboard shortcuts page merged with clipboard history and the system monitor. `SUPER + /` opens the shortcuts page.
- IPC labels for the clipboard and monitor binds added to the shortcuts page.

## 4b
- Clipboard history (`SUPER + V`) with History and Pinned tabs, and the system monitor (`SUPER + I`).

## 4a.6
- Keyboard shortcuts page that reads your Lua config live.

## 4a.5: grey screen / "locker thinks it is locked"
After an unlock, the locker kept a stale state (it relied on a change signal that Quickshell did not send), so the next lock
drew an invisible UI (grey) and `lock-stop` refused because it believed the screen was still locked. The controller now keeps its own
record of the lock, cleans up itself at unlock, and every lock starts from a clean state.
- `kurenai-ctl lock-status` / `validate` tell you when the state is stale (you are on the desktop but the locker says "locked").
- `kurenai-ctl lock-reset` (run inside your graphical session) clears it: removes the re-lock flag and restarts the locker.
- The supervisor refuses to start without `WAYLAND_DISPLAY` (a TTY) and exits when its Wayland session is gone, so a leftover
  supervisor can no longer crash-loop or block the next session's supervisor.
- hypridle was never the problem: `hypridle -v` showed it receiving the logind lock, running `lock_cmd`, and Hyprland confirming the lock.

## 4a.1
- **Fixed: labels missing on centred buttons** (power-profile Saver/Balanced/Performance, Sound/Network/Bluetooth shortcuts, calendar Today,
  power-menu Cancel, media Player n/m). A sizing loop made the label zero-width. `Btn.qml` now sizes centred labels from the text itself.
- **Toggle tiles** (Do not disturb / Keep awake / Night light) are stacked (icon above label) so their names are no longer cut off.
- **Live brightness:** the slider and the brightness OSD follow Fn keys and any other brightness change immediately, no bind edits needed.
- `kurenai-ctl validate`: lock-screen hint says what to install; direct `poweroff`/`reboot` keybinds are a note, not a warning (your choice);
  checks `udevadm` and warns if more than one backlight device exists (the shell and your keys must use the same one).

## 4a
- Media panel and bar item (MPRIS), calendar, on-screen display, power menu.

## Earlier
- Core shell (bar, notifications, launcher, quick settings, Hyprland theme), lock screen, installer and `kurenai-ctl`.
