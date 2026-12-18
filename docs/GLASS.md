# Glass (the hyprglass plugin)

[Back to the README](../README.md)

Optional. KURENAI works without it. The plugin is [hyprglass](https://github.com/hyprnux/hyprglass): blur, edge bend, a thin edge line and grain behind translucent windows and behind the shell's own bar and panels.

## If it froze your machine (read this first)

The first version of `kurenai-glass.lua` loaded the plugin WHILE Hyprland was still reading its config. hyprglass documents that route as able to stop Hyprland from ever finishing its start ("Hyprland never finishes starting with the plugin in hyprland.lua"). Loading the same file from a running session (`hyprpm reload`) is the route that worked for you, so the current version does that.

**Get your desktop back (no sudo, nothing is deleted):**
1. Open a TTY: `Ctrl+Alt+F3` at the login screen (SDDM) BEFORE you log in. If the machine is frozen solid, hold the power button, boot, and do this first.
   If you cannot reach a TTY at all: at the boot menu press `e`, add `systemd.unit=multi-user.target` to the `linux` line, boot, log in on the text console.
2. Log in there and run: `kurenai-ctl disable-glass`
   (If `kurenai-ctl` is not on PATH: `~/.local/bin/kurenai-ctl disable-glass`.) It removes ONE line from `~/.config/hypr/hyprland.lua` and keeps a copy next to it.
   Without kurenai-ctl: `sed -i '/KURENAI-GLASS-HOOK/d' ~/.config/hypr/hyprland.lua`.
3. Log in to the desktop as usual.

**Then update:** install the new KURENAI (`./install.sh`). It REPLACES the old `kurenai-glass.lua` on purpose (your old copy goes to `~/.local/share/kurenai/replaced-*/kurenai-glass.lua.v1`; a `PROFILE = "lite"` choice is carried over). Do not keep the old file.

**Confirm what happened (read-only, run from a TTY or the desktop):**
- `kurenai-ctl glass-status` is the one-stop report: hook, loader mode, safety state, last lines of the start log, hyprpm, running plugin, config errors.
- Did the whole machine freeze, or only Hyprland? If Ctrl+Alt+F3 still gave a login prompt, only Hyprland hung. If the keyboard was dead too (Caps Lock light does not toggle), it is the GPU or kernel: look at `journalctl -b -1 -k --no-pager | grep -iE "nvidia|NVRM|Xid|i915|drm|hang|timeout"` (`-b -1` = the previous boot).
- The end of the previous boot: `journalctl -b -1 --no-pager | tail -80`.
- Hyprland's own crash report and log, if it got that far: `ls -t ~/.cache/hyprland | head`, then read the newest file.
- Anything in your OWN config that waits for a command at the top level (the plugin documents this as the usual cause): `grep -nE 'popen|os\.execute|hyprctl|hyprpm|plugin' ~/.config/hypr/*.lua` (lines inside `hl.on("hyprland.start", ...)` are fine; a bare line at the top is not).
- `hyprpm list` and `hyprctl version`: the plugin must be built for the Hyprland you run (`hyprpm update` after a Hyprland update).

## What each side does

| Part | Who does it |
|---|---|
| Builds and installs the plugin | you, once, with `hyprpm` (as your own user) |
| Loads it at every login | `kurenai-glass.lua` starts `~/.local/bin/kurenai-glass-start` when Hyprland is READY (the `hyprland.start` event) |
| Applies the glass settings | `kurenai-glass.lua`, once the plugin exists (the start script re-reads the config) |
| Makes the bar and panels see-through | `kurenai-conf set glassOpacity 72` (Settings > Bar and panels > Glass opacity) |
| Makes your windows see-through | the app itself (for kitty: `background_opacity 0.8` in kitty.conf) |

Glass only shows where something is translucent. A solid window has nothing to look through.

## Set up

1. Install the plugin once: `hyprpm add https://github.com/hyprnux/hyprglass` then `hyprpm enable hyprglass`.
2. Remove the old glass block you pasted into `hyprland.lua` (the `if hl.plugin.hyprglass then ... end` part) and any `hyprpm reload` / `hl.plugin.load` line. KURENAI's module replaces them. Two loaders = the second copy is refused ("Paused: already loaded").
3. `kurenai-ctl enable-glass`, then log out and in. (It loads at the next login; to try it now without logging out, run `hyprpm reload -n` once yourself.)
4. Optional: `kurenai-conf set glassOpacity 72` (shell only).

Undo: `kurenai-ctl disable-glass` and `kurenai-conf reset glassOpacity`.

## The safety net

`kurenai-glass-start` writes `~/.local/state/kurenai/glass.starting` first thing and deletes it after 30 s of the session still being alive. If the machine freezes or Hyprland dies inside those 30 s, the stamp is left behind, and the NEXT start:
- writes `glass.disabled`, loads nothing, shows a notification, and `kurenai-glass.lua` skips the whole glass config;
- stays off until you run `kurenai-ctl glass-reset` (after you have found out why: `kurenai-ctl glass-status` shows the log).

Limits: a freeze later than 30 s after login is not caught (use `disable-glass` from a TTY). A hard power-off within 30 s of logging in also trips it; `glass-reset` undoes that. The log is `~/.local/state/kurenai/glass-start.log`.

## Applying glass without logging out
`kurenai-ctl glass-now` loads the plugin in this session if needed and then re-reads your config. Use it instead of a bare `hyprpm reload`: that loads the plugin with its own defaults, and the KURENAI settings (tint, glass on the bar and panels) only apply once the config is read again with the plugin present. It refuses while the safety net has glass off (`kurenai-ctl glass-reset` first).

## Knobs in kurenai-glass.lua

- `PROFILE = "full"` or `"lite"`. Lite: no grain, no edge line, less bend, 2 blur passes, no glass on the shell (windows only). Use it on battery or if the GPU struggles.
- `LOADER = "start"` (default) | `"none"` (you load it yourself, e.g. `hyprpm reload -n` by hand) | `"config"` (the old route, can stop Hyprland from starting).
- `SO = "/path/to/hyprglass.so"`, only for `LOADER = "config"`.
- `WINDOW_PRESET = nil` | `"shizuku"` | `"kiri"` | `"sumi"` | `"urushi"`: the preset windows get by default. `nil` keeps your `clear` preset, so nothing changes until you choose.
- `PANEL_PRESET = "kurenai-panel"` (default) or one of the four designs: the preset the bar and the shell panels get.

The file is yours to edit; the installer never overwrites an edited version 2 file (it saves the new one as `.new`).

## What is configured

- Charcoal glass (`#242424` at about 22%), dark theme, your `clear` and `contrasted` presets kept as they were, one new preset `kurenai-panel` for the shell.
- The shell's layers by their exact names: `kurenai-bar` (full-width strip), the ten panel and popup layers (`contour` mode, so the CARD gets its own edge and not the whole transparent screen layer), `kurenai-osd` excluded.
- Glass off for `mpv` and for fullscreen windows.
- The layers you had listed (`waybar`, `swaync`, `quickshell:bezel`, `debug-panel`) were the plugin README's examples and are not part of KURENAI; they are not in the module. Your old block is in the backup `kurenai-ctl enable-glass` makes.

## Designs: Shizuku, Kiri, Sumi, Urushi

![The four designs on a stand-in scene](img/glass-designs-sheet.jpg)

`hypr/kurenai-glass-designs.lua` registers four presets. It only **registers** them: until you pick one (`WINDOW_PRESET`, `PANEL_PRESET`, or a window tag) the look is exactly what it was. It is loaded through `pcall`, so a mistake in it can cost you the designs and never the start. Colours in it are `0xRRGGBBAA` (alpha last); every key was checked against the plugin's option list.

| Design | Look | Good for | Not for |
|---|---|---|---|
| **Shizuku** 雫 | Liquid glass: nearly sharp backdrop, a bent and colour-split rim, a bright corner reflection | notification cards, media and quick-settings cards (about 80 px tall or more, little text) | the 36 px bar (it would be all rim), long text |
| **Kiri** 霧 | Frosted glassmorphism: heavy soft blur, milky bone tint, fine grain | launcher, clipboard, sysmon | anything where you want to see the wallpaper clearly |
| **Sumi** 墨 | Smoked ink glass: dark, calm, a faint vermilion light on the focused window | terminal, editor, the bar | |
| **Urushi** 漆 | Red lacquer: deep vermilion tint, strong edge reflection | notifications, power menu, accent cards | big windows you read for hours |

![Shizuku's rim on a grid](img/glass-shizuku-lens.jpg)

The lens only shows against a crisp backdrop, which is why Shizuku blurs so little (0.2). On a busy wallpaper it can look noisy; Kiri is the quiet choice.

### Use them

```lua
-- in kurenai-glass.lua (the two knobs at the top)
local WINDOW_PRESET = "sumi"       -- every window
local PANEL_PRESET  = "kiri"       -- the bar and the shell panels

-- or per window, with a tag (same mechanism as the mpv line in that file); put it after the presets are registered
hl.window_rule({ match = { class = "kitty" }, tag = "+hyprglass_preset_sumi" })
```

A shell layer can get its own design: change the `preset =` of that name in the layer loop of `kurenai-glass.lua`. Edit the existing line; I have not checked what the plugin does when one namespace is listed twice.
Apply without logging out: `kurenai-ctl glass-now`, then `hyprctl configerrors` (empty is good). Undo: set both knobs back (`nil` and `"kurenai-panel"`), or `kurenai-ctl disable-glass`.

### Text on the glass

Measured on the stand-in scene in the picture, with bone `#F4E8BE` text laid directly on the glass (WCAG contrast; 4.5 is the usual minimum for body text):

| | window | card | notification |
|---|---|---|---|
| Shizuku | 13.2 | 8.9 | 5.2 |
| Kiri | 9.2 | 5.6 | 3.6 |
| Sumi | 14.5 | 12.8 | 11.0 |
| Urushi | 11.3 | 7.2 | 4.9 |

Those are the typical (median) values. Behind a bright spot (the 95th percentile of the same scene) Shizuku falls to 1.5-3.2, Kiri to 1.2-2.4 and Urushi to 1.8-4.0; Sumi stays above 5.8. Your wallpaper and the panels' own background decide the real numbers, so treat this as a ranking, not a promise: **Sumi is the safest for text, Kiri is the weakest.**

### Things to know

- A preset's own values win over your global `hg.config`, so `PROFILE = "lite"` does **not** make these four lighter. Their blur passes are fixed in the preset (Shizuku 1, the others 3). Keep `clear` on battery.
- Panels only show glass where the shell is translucent: `kurenai-conf set glassOpacity 70`. Kitty needs `background_opacity` below 1 for the same reason.
- Already edited `kurenai-glass.lua`? The installer keeps yours and saves the new one as `kurenai-glass.lua.new`. The designs file is copied if it is missing. Add the four knobs and the `pcall(function() require("kurenai-glass-designs")(hg) end)` block from the new file by hand; `kurenai-ctl glass-status` says if the designs are installed but not required.
- `hypr/src/glass_designs.py` generates the Lua file (standard library only): change values there and run `python3 -I hypr/src/glass_designs.py`.

**How the pictures were made, and what that does not prove.** They are not screenshots of Hyprland. The plugin's own shaders were run in a headless browser (WebGL2, software rendering) over a stand-in dusk scene, with the blur and sampling re-implemented to follow the plugin's source. The real plugin, your GPU and your wallpaper were not involved, so colours and blur strength on your machine will differ. The shader files themselves are not shipped here.

## Cost

Blur and refraction run on the GPU every time something moves behind the glass. On a hybrid laptop Hyprland usually draws on the integrated GPU (check which one yours uses). If it gets warm or sluggish: `PROFILE = "lite"`, or `kurenai-ctl disable-glass`.

## Verified, and not

Verified here: every key the module passes to the plugin exists in the plugin's source (checked against its option list, with a deliberate typo as a control); the module loads in the real Hyprland 0.57.0 Lua engine and `--verify-config` accepts it in all three loader modes and with the safety switch present; the start script, the stale-stamp trip, the SIGTERM and hard-kill cases, the hook, status, disable, reset and rollback behave in a throwaway home with a fake `hyprctl` and `hyprpm`; the upgrade from the first version replaces it and keeps a backup; the shell renders in a real Quickshell with the bar and cards translucent at 70% and unchanged at 100%.

NOT verified for the four designs: loading them in a real Hyprland, how they look on a real wallpaper, GPU load, the lens on `contour` layers, and the plugin's `adaptive` text-colour options (not tried). Sandbox-checked only: the Lua parses and runs under a stub, the values match the preview, and the key names exist in the plugin source.

NOT verified: the plugin itself was never run, because this sandbox has no GPU and Hyprland cannot start here. I have not reproduced your freeze. That loading during the config read is the cause is an inference from the plugin's documentation plus your observation that `hyprpm reload` works; it is not confirmed. If the new version also freezes, the safety net switches glass off at the next start and the log says how far it got: send me `kurenai-ctl glass-status` and the `journalctl` lines above. The look (tint, bevel, grain, blur numbers) is untuned.
