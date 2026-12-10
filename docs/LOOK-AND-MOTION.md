# Look and motion in Hyprland

[Back to the README](../README.md)

What `~/.config/hypr/kurenai.lua` does to your windows, why, and how to change it. It is the only KURENAI file that styles windows; it is loaded as the last thing in `hyprland.lua`, so it wins over any "LOOK AND FEEL" block you wrote or kept from the default config. Your own block is not edited: switch the hook off (`kurenai-ctl disable`) and your old look is back.

## The look, in one line

**Ink and seal.** A quiet charcoal desktop; the window you are in wears a vermilion frame (the seal), the others step back. Sizes sit on the shell's 4 px grid so a window and a panel beside it read as one family.

| Part | Value | Why |
|---|---|---|
| Gaps | 4 px between windows, 8 px to the screen edge | the shell's `s1` and `s2` |
| Corners | radius 10, power 2 (round) | the shell's panel radius (`rMd`) and the same round corner as the panels |
| Frame | 2 px; focused = vermilion to deep red at 45 degrees, unfocused = the quiet raised grey; floating windows = teal | focus is readable at a glance; tiled vs floating too |
| Other windows | dimmed 8%, fully opaque | text stays crisp. Dimming is cheaper than see-through windows, which must be blended with what is behind them on every frame |
| Shadow | range 16, lowered 4 px, warm near-black; lighter on unfocused windows | a window sits on the desktop like paper on a table |
| Blur | off | see "Blur" below |

## The motion

Three rules: **arriving things ease out** (fast start, long soft landing); **leaving things ease in** and are quicker than they came; **a state change** (focus, dim, frame colour) **is a short fade, never a movement**. Nothing bounces.

| What | How | About how long |
|---|---|---|
| A window opens | grows from 92% on a spring (`kurenaiSettle`, overshoot under 1%) and fades in | a quarter of a second |
| A window closes | shrinks to 96% and fades out, ease-in | 150 ms |
| Tiles move or resize (new window, close, keybind resize) | spring `kurenaiGlide`, no overshoot | a third of a second |
| Focus moves | frame colour, shadow, dim and opacity ease between windows | 160 to 200 ms |
| Switching workspace | a 10% slide with a fade (the same picture the workspace overview uses) | 240 ms |
| Special workspace (scratchpad) | a 12% vertical slide with a fade | 240 ms |
| The shell's bar, panels, notifications | fade in 180 ms, out 130 ms | |
| **Reduce motion** (Settings, or `kurenai-conf set reduceMotion true`) | every Hyprland animation off, then `hyprctl reload` | |

A spring's `speed` is ignored by Hyprland (its own physics decide when it stops); the times above are for the springs' physics, worked out from the numbers, not measured on a screen.

### Why not the stock spring?

The default config's `easy` spring comes in two shapes. Older copies have `mass = 3, stiffness = 238, damping = 24`: that spring overshoots by about 20% and takes close to a second to stop, which is why windows can feel floaty. The 0.57 example file uses `mass = 1` with the same other numbers (about 2% overshoot, 0.4 s). KURENAI's two springs are tighter than both and settle without a visible bounce.

## Change it

Open `~/.config/hypr/kurenai.lua`. The knobs are at the top:

| Knob | Default | What it does |
|---|---|---|
| `ENABLE_BLUR` | `false` | blur behind translucent windows and the shell. Costs GPU: on the hybrid Intel/NVIDIA laptop leave it off first |
| `FLOAT_ACCENT` | `true` | teal frame on floating windows |
| `DIM_INACTIVE` | `true` | dim other windows 8%. `false` goes back to making them 96% opaque |
| `ROUNDING_POWER` | `2.0` | 2 is round, the same as the shell's panels. 3 to 4 is a softer squircle; the panels then differ slightly from the windows |
| `LANTERN` | `false` | a faint vermilion glow just inside the focused window (`decoration:glow`, new in Hyprland 0.57; older versions list it in `hyprctl configerrors`) |

Then `hyprctl reload`, and `hyprctl configerrors` should print nothing. To change the speeds, edit the numbers in the "animations" section: for a bezier, `speed` is in deciseconds (2.2 is about 220 ms); for a spring, change `stiffness` (higher is faster) and `damping` (higher is less bounce; about `2 * sqrt(stiffness)` is no bounce at all).

Left out on purpose: **wobble** and **motion blur** (both exist in 0.57, both cost GPU on every frame a window moves; try them from the Hyprland wiki if you want them), and the **border-angle animation** (its `loop` style makes Hyprland render continuously and drains the battery). Your layout (`monocle`, `dwindle`, ...), `allow_tearing` and `resize_on_border` are not touched.

## Blur

`ENABLE_BLUR = true` turns on the ordinary (kawase) blur at size 4, 2 passes, a little noise, and a layer rule so the shell's panels blur too. The liquid-glass look is a different module with a plugin: [GLASS.md](GLASS.md). Do not run both.

## Undo

- One line: `kurenai-ctl disable` takes the hook out of `hyprland.lua` (a backup is made first), then `hyprctl reload`.
- This file only: an install or upgrade moves your old copy to `~/.local/share/kurenai/replaced-<timestamp>/kurenai.lua` before it puts the new one in. Copy it back and `hyprctl reload`. (The same applies the other way: knobs you changed in the old copy have to be set again in the new one.)

## What was checked

- **Checked** with a stand-in for the `hl` API whose rules (option names, types and ranges, animation leaves, curve rules, which styles each leaf accepts, rule effects) are read from the Hyprland **0.57.2 source**: every key, curve, leaf and style the file uses is one 0.57.2 declares and accepts, the same run rejects ten kinds of wrong input, the reduce-motion switch, each knob, wallpaper colours, a broken colours file and one failing section were all exercised. 40 checks.
- **Not checked:** on a real Hyprland (this file has not been loaded by one), how it looks, and how it feels on your GPU. The spring times are calculated from the physics in the source, not measured. If `hyprctl configerrors` prints anything after the reload, send me the line.
