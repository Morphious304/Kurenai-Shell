# Workspaces: overview, hover preview, window icons

[Back to the README](../README.md)

Three things that work together. They sit next to your own `SUPER + H` number picker; nothing of yours is changed.

| What | Where | How you use it |
|---|---|---|
| **Overview** | whole screen | `SUPER + O`: every workspace as a small copy of the screen, windows in place. Search, jump to 1 to 99. |
| **Hover preview** | under the workspace dots, top left | rest the pointer on a dot: a picture of that workspace and its windows |
| **Window icons** | bar centre (replaces the title text) | one icon per window on this screen's workspace; hover to switch |

---

## 1. The overview (`SUPER + O`)

- Opens with the workspace you are on selected. Windows are drawn where they really are, with a footer under each screen: the workspace number and one icon per window (the lit one is the window you are in).
- **Type** to search windows by app name or title. Several words all have to match. Matching windows stay lit, the others fade, workspaces without a match disappear. `Enter` focuses the selected window (and so switches to its workspace).
- **Type a number** (1 to 99): it jumps to that workspace even if it is empty or does not exist yet, like your picker. `Enter` goes.
- Keys: arrows or `Tab` / `Shift+Tab` move, `Enter` goes, `Esc` closes. Mouse: click a window to focus it, click a screen to go to its workspace, click a footer icon to reach a window that is hidden behind another (monocle, floating over tiled).
- Windows on the **scratchpad** (special workspaces) get an `S` card; `Enter` toggles that scratchpad.
- Command line: `qs -c kurenai ipc call overview toggle` (also `open`, `close`).
- Rebind or switch off the key: `kurenai-conf binds set "SUPER + O" "SUPER + TAB"` (or `-` to switch it off).

## 2. Hover preview

Rest the pointer on a workspace dot for 0.3 s: a card appears under it, like a browser's tab preview. Move to the next dot and it swaps at once; leave and it goes. Move the pointer into the card and you can click a window in it to focus that window. Middle-click a dot opens the full overview.

## 3. Window icons in the bar centre

- The window you are in: full colour, a soft plate and a vermilion rule under it. The others are faded and brighten under the pointer. A small amber dot marks a window that wants attention.
- **Hover** an icon for a quarter of a second and that window is focused; a click does it at once. A tooltip shows the full title.
- More windows than fit (or than the limit, 12): the rest become `+N`, which opens the overview.
- An empty workspace shows a muted "Desktop".

**The pointer stays on the bar.** Hyprland's "focus this window" always moves the pointer into that window (read from its source: `Actions::focus` calls `warpCursor()`; only `cursor:no_warps` turns it off). For hover-to-switch that would throw the pointer off the bar after the first icon, so the shell puts it back (`hl.dsp.cursor.move`) a few milliseconds later. You do not need `no_warps`. Clicking an icon does the same.

---

## Settings (Settings > Panels > "Workspaces", or `kurenai-conf`)

| Key | Default | What it does |
|---|---|---|
| `stripEnabled` | on | off: the bar centre shows the active window's title again |
| `stripHoverFocus` | on | hover an icon to focus it |
| `stripHoverDelay` | 250 ms | how long the pointer must rest first |
| `stripMaxIcons` | 12 | more become `+N` |
| `previewOnHover` | on | the hover preview |
| `previewDelay` | 300 ms | before the first preview appears |
| `previewLive` | on | live video in the preview of a visible workspace (off: a still frame) |
| `overviewLive` | on | live video in the overview for visible workspaces (off: still frames, lighter on the GPU) |
| `overviewColumns` | 4 | screens per row |
| `overviewCardWidth` | 250 | width of one screen picture in the overview (px) |
| `previewWidth` | 240 | width of the hover preview picture (px) |

Example: `kurenai-conf set stripHoverFocus false`. Settings are read live.

## How "live" works, and its limits

- Pictures of windows come from Hyprland's toplevel-export protocol, through Quickshell. Only windows on a workspace that is **on screen** are live video. A window on another workspace is a **still frame** taken when the overview or preview opened (a hidden window is not redrawn by its app, so its picture can be out of date; this is expected behaviour, not seen on a real session).
- If a picture cannot be captured (permissions, a window that has not drawn yet, a window Hyprland will not hand over) that window shows its icon and title on a dark tile instead; a capture that Hyprland ended is tried again up to 3 times. Nothing is captured while the overview or the preview is closed.
- If you turned on Hyprland's permission system (`ecosystem:enforce_permissions`), the shell may have to be allowed to capture windows. Check Hyprland's permission documentation; this was not tested.
- Positions and sizes come from Hyprland's window list. The shell asks again when a window opens, closes, moves or changes focus, and once a second while the overview or a preview is open (resizing with the mouse sends no event).
- Cost: live video of a few windows is cheap; many large windows at 4K on the Intel/NVIDIA hybrid path is the case to watch. `overviewLive` and `previewLive` off removes it.

## What was tested, and what was not

## Why the panels and your workspace switches used to fight

Every KURENAI panel (quick settings, launcher, notifications, the overview, ...) holds the keyboard while it is open. In that state Hyprland 0.57 refuses to give keyboard focus to a window, so a workspace switch made meanwhile changes the workspace but not Hyprland's "focused window"; when the panel closes it re-focuses that old window and drags you back. `FocusGuard.qml` handles it: the overview closes first and sends its command ~90 ms later; for any panel, if you are put back on the workspace you opened it from, you are sent again to the one you closed it on (it watches ~0.6 s, three tries at most, and leaves any other switch alone).

Tested in a sandbox (not your machine): the real shell under a headless Wayland compositor (sway) against a **stand-in for Hyprland's IPC socket** that answers the same messages Quickshell reads, with scripted windows. Checked there: window icons appear, light and fade, follow open / close / retitle / move, collapse into `+N`; hover-to-switch sends the focus command, and does not when switched off; the hover preview appears after the delay, swaps between dots, stays while the pointer is inside it, hides on leave, and a click in it focuses a window; the overview opens from the IPC call, search narrows by name, `Enter` focuses the match, a typed number jumps (including a non-existent workspace), arrow keys move, no match does nothing, a resize that sends no event shows up while it is open, scratchpad windows get an `S` card; the setting switches; with a stand-in that refuses window focus while a panel is up and pulls back to the old window when it goes: the overview ends on the workspace or window you chose, and Esc after a switch stays put (the previous code failed both); hover-to-switch sends the focus command then puts the pointer back inside the bar, and sweeping over several icons switches each. The QML files all parse, and the keybind line is accepted by a real Hyprland 0.57 config check.

**Not** tested:
- A real Hyprland session. The stand-in is not Hyprland: real window events, timing and focus behaviour may differ.
- **Live video itself.** The sandbox compositor has no toplevel-export, so windows were drawn in their fallback form (icon and title). The capture code is Quickshell's `ScreencopyView`, used as its documentation describes.
- More than one monitor, fractional scaling, rotated monitors, fullscreen windows, grouped windows.
- Real app icons (the sandbox has no icon theme; letter tiles show instead), and your NVIDIA/Intel setup.
- Focusing a window on a scratchpad by clicking it (the dispatch is sent; its effect was not seen).

If something looks wrong, `kurenai-ctl restart`, then see [TROUBLESHOOTING](TROUBLESHOOTING.md).
