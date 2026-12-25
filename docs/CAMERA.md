# Camera (optional)

[Back to the README](../README.md)

A small camera app in the KURENAI look: photos and video from the built-in camera, a **Minimal** mode and a **Pro** mode. It is its own Quickshell config (`qs -c kurenai-camera`), separate from the shell, and **it is not installed by default**.

> [!NOTE]
> Written from the app's own source. It has been syntax-checked and its install, refresh and uninstall were run in a throwaway home folder, but the author of this page has **not run the app against a camera**. The behaviour below is what the code does.

## Install, open, remove

```bash
# from the KURENAI folder
bash bin/kurenai-camera install     # copies the app, the launcher and an application entry (Rofi lists "KURENAI Camera")
kurenai-camera                      # open it (a second start focuses the first window)
kurenai-camera --debug              # open it in this terminal with the live log
kurenai-camera status               # what is installed, which tools are missing
kurenai-camera uninstall            # moves the app aside (nothing deleted), removes the launcher and the entry
kurenai-camera desktop-entry [install|remove]
```

- It lands in `~/.config/quickshell/kurenai-camera` and `~/.local/bin/kurenai-camera`. An older copy is moved to `~/.local/share/kurenai/replaced-<time>/`, never deleted.
- `bash install.sh` (upgrade) refreshes the camera **only if it is already installed**. `kurenai-ctl rollback` uninstalls it. Your photos, videos and `~/.config/kurenai-camera` are never touched by either.
- It uses the shell's colours: the installer copies the shell's `Theme.qml` into the app. The "Wallpaper colours" button in the logo menu switches between those and the built-in KURENAI colours.

## From the shell

- **Quick settings > Camera** (the tile to the right of Settings and App colours) opens a small Camera panel in the same spot as quick settings. **Open camera** starts the app, and starting it again focuses the window that is already open.
- The same panel from the command line: `qs -c kurenai ipc call camera toggle|open|close`. There is no key bound to it by default.
- **While the app is open** the panel can use it: the shutter (**Take photo**, **Record**, **Stop recording**, or cancel a running timer), **Photo / Video**, and **Show window**. It asks the app once a second, only while the panel is open. From a terminal: `kurenai-camera control status|press|photo|video|show`. This reaches the installed app (`qs -c kurenai-camera`), not one started from a repo folder.
- The shell never opens the camera device itself, so the shell can run with the camera app closed or not installed. Not installed: Open camera shows a notification with the install command.
- With the glass plugin on, the panel is listed as `kurenai-camera-panel` in `kurenai-glass.lua`.

### The gallery in the panel

The **folder button** at the top of the panel shows what the camera saved: a Photos tab and a Videos tab, newest first. Click selects, Ctrl+click adds, double-click opens with your default app.

| Button | What it does |
|---|---|
| **Copy** | Puts the selected files on the clipboard as a file list (`text/uri-list`). |
| **Copy path** | Puts their paths on the clipboard as plain text. Works everywhere. |
| **Show in yazi** | Opens your terminal (the `terminal` setting) with yazi, the file highlighted. One file at a time. |
| **Delete** | Moves them to the trash (`gio trash`), so they can be restored. It does not ask first. |

There is **no Cut button**: the clipboard list only says which files, not "move them", and pasting into yazi always copies. To move a file, use **Show in yazi**, then `x` and `p` inside yazi.

### Pasting into yazi

Yazi's own `p` pastes only what was yanked inside yazi. For what the gallery copied, open yazi **in kitty**, go to the folder you want and press **Ctrl+Shift+V** (kitty's normal paste). This is built into yazi 26.8.15 and newer with kitty 0.44.1 and newer: no plugin is needed. The files are copied, not moved.

In another terminal, or with an older yazi, this paste does not work. The panel says so after Copy, or says that yazi is missing.

### Dragging files out

Drag a tile onto another window: yazi in kitty, a browser's upload box, and so on. It always copies. If the tile is part of a selection, the whole selection goes. While you drag, the panel lets the pointer through everywhere outside itself; the panel stays open afterwards. You cannot drop onto a window that the panel itself covers.

## What it needs

| Package | Why | Missing means |
|---|---|---|
| `quickshell` | runs it | it cannot start |
| `qt6-multimedia` and `qt6-multimedia-ffmpeg` | picture and recording | no picture or no recording |
| `v4l-utils` | Pro mode: the camera's own controls (`v4l2-ctl`) | no Pro sliders |
| `ffmpeg` | finishes videos | videos cannot be finished |
| `libjpeg-turbo` | `jpegtran`: mirrors photos without re-compressing | photos cannot be mirrored |
| `wl-clipboard` | the Copy button in the photo review | Copy says to install it |

They are listed as optional packages in the installer's Customize screen; they are in no profile.

It looks for a **1280x720** mode at 29 fps or more on the camera. The default device is `/dev/video0`; for another: `KCAM_DEV=/dev/video2 kurenai-camera`.

## Using it

- **Space** or **Enter**: take a photo, or start and stop a recording. **P**: Minimal and Pro. **Esc**: cancel a running timer.
- The picture fills the window and the controls float over it. Top left is the 紅 logo, which opens the app menu (below); at the top centre, **Photo** and **Video** (Video also has Pause and Snapshot beside the shutter); at the top right, the camera's resolution and frame rate, and **Pro**.
- The **right rail** (Minimal mode) holds Timer (off, 3 s, 10 s), Low light, Mirror and Mic (video only). Pro mode fades it into the Pro panel, a floating card on the right edge.
- The **logo menu** (click 紅; click it again, click anywhere outside, or press Esc to close it) holds the app's own settings, in five groups: **Shoot** (Timer, Low light, Mirror, Mic), **Appearance** (Grid, Histogram, Wallpaper colours; grid and histogram only show in Pro mode), **Library** (open the photos or videos folder in your file manager), **Camera** (the device, and Reset camera settings) and **Keys**. Like the Pro panel it is as tall as it needs to be and scrolls only when the window is too short. Esc closes the menu before it does anything else.
- Bottom: the last shot (tap to review it), the shutter, and a **Photos** button (**Last video** in Video mode) that does the same as tapping the last shot.
- **Pro mode** has three tabs. *Exposure*: auto or manual exposure and shutter, brightness, gamma, backlight compensation, flicker (off, 50 Hz, 60 Hz), low light. *Colour*: white balance (auto or manual temperature), contrast, saturation, hue, sharpness. *Assist*: grid of thirds, histogram, timer, mirror, mic, colours. A control the camera does not have is not shown. "Reset camera settings" returns the sliders to the camera's defaults. The Pro panel is exactly as tall as the open tab needs and sits centred on the right edge; only when the window is too short to show a whole tab does the panel scroll (the tab row stays put, and a thin bar shows where you are).
- **Review** (open it from the photo strip): Left and Right step through photos, **Delete** moves one to the trash (`gio trash`), **Ctrl+C** copies it to the clipboard, **Esc** or **Space** closes it. A "mirrored copy" is saved as `<name>_mirrored.jpg`; it will not overwrite an existing one.

## Where things go

| What | Where |
|---|---|
| Photos | `~/Pictures/Kurenai Camera/KC_<date>_<time>.jpg` (your XDG Pictures folder) |
| Videos | `~/Videos/Kurenai Camera/KV_<date>_<time>.mp4` (your XDG Videos folder) |
| The app's settings | `~/.config/kurenai-camera/settings.json` |
| The camera's original settings | a temporary file in `$XDG_RUNTIME_DIR` |

## Things it does for safety

- **Your camera's settings come back.** The launcher saves every control with `v4l2-ctl` before the app opens and puts them back when it exits, including after a crash or Ctrl+C (a leftover save file from a crashed run is kept as the true originals). Minimal mode uses those original values.
- **A clip is never left half-written.** Closing the window while recording stops the recording and finishes the file first; then the app quits.
- **A shot is never lost to a mirror failure.** If mirroring a photo fails, the unmirrored photo is saved instead.
- **Videos are finished into a form players accept:** H.264, 4:2:0, 30 fps constant, AAC audio, `faststart`, mirrored if Mirror was on. If the finishing pass fails, the original recording stays.
- The launcher sets `QT_FFMPEG_ENCODING_HW_DEVICE_TYPES=` (empty) so Qt records in software. Without it Qt picked the NVIDIA hardware encoder on the author's machine, which rejected this camera's frames ("Invalid input pixel format").

## If something is wrong

| You see | Try |
|---|---|
| "No 720p camera found" | close other apps that use the camera; check `v4l2-ctl --list-devices`; set `KCAM_DEV` |
| "Recording is not producing video" | run `kurenai-camera --debug` and read the terminal; check `qt6-multimedia-ffmpeg` is installed |
| Pro sliders missing | install `v4l-utils`; `kurenai-camera status` |
| Entry missing in Rofi | `kurenai-camera desktop-entry install` |
