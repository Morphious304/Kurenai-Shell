# Leaving: log out, restart, shut down

[Back to the README](../README.md)

Starting the shell is a small ceremony; leaving it should be one too. When you log out, restart or shut down from the power menu (`SUPER + ESC`), KURENAI does not pull the plug on your apps. It asks each window to close, **waits for them**, and shows you a screen while it does.

## What you see

**The ink wash.** The desktop dims to ink. In the middle: the vermilion seal (紅), what is happening (**Logging out…**, **Restarting…** or **Shutting down…**), one line saying what is closing ("Closing Firefox · 2 apps left"), a hairline progress bar, and a chip for each app. As an app closes its chip fades and is struck through. When everything is closed the ink fills the screen, and then Hyprland exits or the computer restarts or powers off.

**Cancel** is a quiet button at the bottom (and `Esc`). It stops the exit and gives you the desktop back. The computer is **not** restarted or turned off. Apps that had already closed stay closed.

**Force quit** appears greyed with a count-down and can be pressed after 8 seconds. It asks twice ("Really force quit?"), because it ends the apps that are left **without** letting them save. Use it only when something is stuck.

**When an app is asking you something.** An app with unsaved work opens its own "save changes?" window. The ink wash would be in your way, so it steps aside: a small card with the seal appears at the bottom of the screen, and **only the card takes clicks**. You can reach the app's window and answer it; the exit carries on by itself. The script never closes a window that appeared after the exit began: that window is for you.

Apps that are slow but not asking anything are asked again every five seconds or so.

## The pieces

| Piece | What it does |
|---|---|
| `kurenai-session` | The one command the power menu calls: `logout`, `reboot`, `poweroff`, `test`, `status`. It picks the screen (below) and never needs a password. |
| `kurenai-exit` | The helper that does the closing: lists your windows (`hyprctl clients`), asks each to close, watches, and at the end runs the final command (`hyprctl dispatch exit` for log out, `systemctl reboot` or `poweroff` for the others, as you, inside your session). It prints what is happening and the shell draws it. |
| the shell (`ExitScreen.qml`) | Draws the screen above on every monitor, and passes Cancel and Force quit to the helper. |

**Which screen, in this order:**

1. **The KURENAI exit screen** (above), when the shell is running and `kurenai-exit` is installed.
2. **`hyprshutdown`** (Hyprland's own exit screen: see "The fallback screen"), when the shell is not running, or `exitScreen` is set to `hyprshutdown`.
3. **The plain way** (log out = Hyprland's exit, restart and shut down = `systemctl`), when neither is available, or "Close apps first on exit" is off.

The Full install profile installs `hyprshutdown` as the fallback. You do not need it for the KURENAI screen.

## Try it before you rely on it

1. `kurenai-session status`: which screen would be used right now, and why not the other.
2. `kurenai-session test`: shows the screen with **pretend apps** (Terminal, Files, Firefox and an Editor that "does not close", so you see the small card too). Nothing real is closed. Press Cancel or `Esc` to leave it early. This is the way to check how it looks.
3. **Log out** first (save your work), before restart or shut down. Logging out is the same screen with no power action after it.
4. Then restart.

If something is wrong, send me what `kurenai-session status` prints.

## The settings

| Setting | Default | What it does |
|---|---|---|
| `gracefulExit` ("Close apps first on exit") | on | Off: log out is Hyprland's exit, restart and shut down are plain `systemctl`, as before. |
| `exitScreen` ("Exit screen") | kurenai | `hyprshutdown`: use Hyprland's screen first. The other one is still the fallback. |
| `exitVt` ("Console after exit") | 0 (off) | See "A black screen after logging out" below. |

Change them in Settings, or `kurenai-conf set exitScreen hyprshutdown`. `kurenai-session` reads the file itself, so it also obeys them when you run it from a keybind or a terminal.

## What it does not do

- It closes **windows**. A program with no window (a tray-only app, a background service) is not asked; it ends with the session, as it always did.
- If you restart the shell (`kurenai-ctl restart`) in the middle of an exit, the helper stops and **nothing is powered off**. Start the exit again.
- If Hyprland stops answering `hyprctl`, the helper gives up and says so on the screen. It never takes silence for "everything is closed".
- If `systemctl` refuses (for example another user is logged in, or something blocks the shutdown), the screen says "Couldn't shut down" with the reason, and **Close** gets you back. Nothing is forced.
- Force quit sends SIGKILL to the programs that still own a window. That is the only time anything is killed.

## Use it from your own keybind

The power menu is not the only way. `kurenai-session logout` (or `reboot`, `poweroff`) can replace a bind that runs `hyprshutdown`, `systemctl poweroff` or `hyprctl dispatch exit`. KURENAI does not edit your binds for you.

## The fallback screen (hyprshutdown)

When `hyprshutdown` is used (shell not running, or `exitScreen = hyprshutdown`) it is Hyprland's stock screen: a fixed layout whose look you can only change in **colours, corner radii, fonts and text sizes**. The **hyprtoolkit** app colour (Settings, App colours, "Exit screen (hyprshutdown)"; or `kurenai-ctl theme extra hyprtoolkit on`) gives it the shell's ink and vermilion. Without it you get its teal default.

It also lists shell helpers (the bar, the wallpaper daemon, the idle daemon) as if they were apps, and its explanatory text cannot be changed. That is why the KURENAI screen exists. Its debug output goes to `~/.local/share/kurenai/exit.log` (not onto your screen); `kurenai-session status` names the file.

## A black screen after logging out (NVIDIA + SDDM)

On some NVIDIA setups, when Hyprland exits, the display does not switch back to the login screen's console and stays black. A console switch after Hyprland has exited fixes it. KURENAI exposes it as `exitVt`, **off by default**, because it needs one system change that only you should decide on. It works with both screens (`hyprshutdown --vt N`, or the helper's own `chvt` for log out).

It runs `sudo -n chvt N`, and `-n` means it never asks for a password: it only works if sudo is already set to allow `chvt` without one. KURENAI never changes sudo for you. If you want it, you add the rule yourself:

```
sudo visudo -f /etc/sudoers.d/kurenai-chvt
# one line, with your own user name:
youruser ALL=(root) NOPASSWD: /usr/bin/chvt
```

Check the path with `command -v chvt`. Then `kurenai-conf set exitVt 1` (try 1 first; some setups want the console the login manager runs on, which is usually 1 or 2). If the rule is not in place, KURENAI notices (`sudo -n -l chvt` only lists, it never runs anything) and skips the switch. Only do this if you actually see the black screen.

## Undo

- Back to the old behaviour without removing anything: `kurenai-conf set gracefulExit false`.
- Hyprland's screen instead of this one: `kurenai-conf set exitScreen hyprshutdown`.
- Take the hyprshutdown colours off: `kurenai-ctl theme extra hyprtoolkit off` (your own `hyprtoolkit.conf` comes back byte for byte; a file that held only our block is removed).
- Remove the pieces: `~/.local/bin/kurenai-exit` and `kurenai-session` are plain files; `sudo pacman -Rns hyprshutdown` removes the fallback. The power menu falls back by itself.

## What was checked

- **Checked** (sandbox, stand-in programs for `hyprctl`, `systemctl`, `sudo`, `chvt`, `qs`, `hyprshutdown`; the "windows" are blocks of text in the format `hyprctl clients` prints):
  - `kurenai-exit`: close everything then the final command, for all three actions and both config styles (Lua and the old one); no windows; unmapped windows ignored; an app that does not close is shown as waiting and asked again; Cancel; a window that appears is shown as new and **never** closed; Force quit kills a real stuck process, and only after Force quit; `hyprctl` failing at the start or half way gives up without powering off; outside Hyprland; `systemctl` refusing; the screen going away mid-exit; one exit at a time and a stale lock; the pretend-apps preview; `exitVt`.
  - `kurenai-session`: the shell first, then `hyprshutdown`, then plain; a second click; the setting `exitScreen`; `gracefulExit` off; `kurenai-exit` missing; `status`.
  - The screen's QML: parsed, and **rendered offscreen with stand-in Quickshell modules** in every state (closing, struck-through chips, the small card with a dialog, finishing, failed), and the helper's real output was fed through the screen's real parser. The picture is a Qt render with a fallback font, not Quickshell on your machine.
  - 57 + 56 checks in total for the helper and the session.
- **Read from the source** (not run): the Quickshell types used (`PanelWindow`, `Region` mask, layer-shell keyboard focus, `Process`, `SplitParser`, `IpcHandler`, and `qs ipc call` printing the function's return value and failing without a running shell), and that `hyprctl clients` prints `Window <hex> -> <title>:` blocks with `mapped`, `class` and `pid` lines.
- **Not checked:** the screen inside a real Quickshell and Hyprland (layer, input region, keyboard focus on your monitors, how it looks with your wallpaper colours), a real restart or shut down, and how apps like Firefox or your editor respond to being asked to close. The first thing to watch: **log out first, then restart**. If anything misbehaves, `kurenai-conf set gracefulExit false` returns to the old behaviour at once.
