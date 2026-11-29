# The Sumi cursor (墨)

[Back to the README](../README.md)

An ink-brush arrow, a thin bone edge so it reads on dark and light, and one small red **hanko seal**.
21 shapes, in **both** cursor formats, in **one** folder: `Kurenai`.

![The Sumi cursor: full set, palette variants, real sizes](../assets/cursor-sumi.jpg)

---

## 1. The quick way (recommended)

```bash
bash install.sh                      # once; copies the theme and the helper, changes nothing else
kurenai-ctl enable-cursor            # or: kurenai-ctl enable-cursor 32   (size in pixels, 8 to 128, default 24)
kurenai-ctl cursor-status            # read-only check
```

What `enable-cursor` does, in this order:

1. Builds the theme from the colours you use now and puts it in `~/.local/share/icons/Kurenai`.
2. Attaches the cursor to the **app colours**, so it follows the shell theme (section 2).
3. Adds **one marked line** to `hyprland.lua` (a backup is taken first). That line loads `~/.config/hypr/kurenai-cursor.lua`, which sets `XCURSOR_THEME`, `XCURSOR_SIZE`, `HYPRCURSOR_THEME`, `HYPRCURSOR_SIZE` and, once Hyprland is ready, runs `hyprctl setcursor Kurenai SIZE`.
4. Applies it to the running session.

What you will notice:

- The compositor's own cursor and every program started afterwards use it at once.
- Windows that were already open keep the old cursor until you restart them. The environment variables reach everything else at your **next login**.
- If your own config already sets a cursor, `enable-cursor` lists those lines. Both run; the KURENAI line is appended last, so it wins.

**Undo:** `kurenai-ctl disable-cursor` removes the line, stops following the theme, and switches the running session back to the cursor it reported when you enabled this (if it reported one; otherwise your previous cursor returns at the next login). The folder `~/.local/share/icons/Kurenai` is left in place; delete it yourself if you want it gone.

---

## 2. It follows the shell theme

With **wallpaper colours** on (`kurenai-ctl theme on`), every new wallpaper recolours the shell. The cursor is one of the **app colours** (like kitty or GTK), so it is rebuilt from the same colours:

| Part of the cursor | Shell colour it takes | Built-in value |
|---|---|---|
| Ink body | `bg` | `#242424` |
| Bone edge | `text` | `#F4E8BE` |
| Hanko seal, crosshair dot, spinner | `accent` | `#F04436` |
| Thin glyph strokes (plus, link arrow, slash, zoom sign) | `accentText` | `#FF6B5C` |

- The same readability check the other app colours use runs first (text on background at least 7:1, and so on). If a palette fails it, **nothing is replaced** and the cursor you have stays.
- `kurenai-ctl theme accent vermilion` keeps the seal red; only the body and edge follow.
- `kurenai-ctl theme off` (or `reset`) puts the built-in colours back, cursor included.
- Switch just this part: `kurenai-ctl theme extra cursor off` (back to the default colours, stops following) and `... on`. In Settings it is on the **App colours** page; the **Startup and hooks** page has the on/off switch for the session.
- A rebuild takes about two to three seconds and happens only when the colours really changed. **Already-open windows keep the colours they had** until restarted; Hyprland itself switches at once.

**What the recolouring needs** (each format only needs its own tools; if one is missing that format keeps its last build and `cursor-status` says so):

| Format | Tools | Arch package (check with `command -v`) |
|---|---|---|
| Xcursor | `rsvg-convert` and `xcursorgen` | `librsvg`, `xorg-xcursorgen` |
| hyprcursor | `hyprcursor-util` | `hyprcursor` (the package Hyprland itself depends on; confirm with `command -v hyprcursor-util`) |

Without any of them you still get the Sumi cursor in the default colours (`kurenai-ctl cursor-install`, or the manual steps below).

---

## 3. By hand: Xcursor

Xcursor is what XWayland apps, GTK, Qt, Electron and Firefox read.

1. Copy the theme folder:

   ```bash
   mkdir -p ~/.local/share/icons
   cp -r cursor/dist/Kurenai ~/.local/share/icons/Kurenai      # from the repository; or: kurenai-ctl cursor-install
   ```

   (`~/.icons/Kurenai` also works for older programs. One of the two is enough.)

2. Choose it for the session. In `hyprland.lua` (Lua config):

   ```lua
   hl.env("XCURSOR_THEME", "Kurenai")
   hl.env("XCURSOR_SIZE", "24")
   ```

3. GTK programs also read the GTK setting. Hyprland copies its cursor theme and size into it by itself (`cursor:sync_gsettings_theme`, on by default). To set it yourself:

   ```bash
   gsettings set org.gnome.desktop.interface cursor-theme 'Kurenai'
   gsettings set org.gnome.desktop.interface cursor-size 24
   ```

4. Qt programs use `XCURSOR_THEME` / `XCURSOR_SIZE` from step 2. Log out and in so every program sees them.

5. **Flatpak** apps run in a sandbox and may not see `~/.local/share/icons`. If one shows the wrong cursor, give it read access: `flatpak override --user --filesystem=xdg-data/icons:ro` (not tested here).

The folder holds real files for 21 cursors plus about 70 **alias names** (symlinks) for the names different toolkits ask for (`left_ptr`, `default`, `arrow`, `hand2`, `pointer`, `xterm`, `sb_h_double_arrow`, `size_hor`, `dnd-copy` ...). Sizes 24, 32, 48, 64 and 96 are inside each file; the program picks the nearest to `XCURSOR_SIZE`. `index.theme` has `Inherits=Adwaita`, so a name the theme lacks falls back to Adwaita when that is installed.

---

## 4. By hand: hyprcursor

hyprcursor is Hyprland's own vector format: the cursor stays sharp at any scale.

1. The same folder holds it. After the copy in section 3 it is already there (`manifest.hl` and `hyprcursors/*.hlc` inside `~/.local/share/icons/Kurenai`).

2. Choose it for the session, in `hyprland.lua`:

   ```lua
   hl.env("HYPRCURSOR_THEME", "Kurenai")
   hl.env("HYPRCURSOR_SIZE", "24")
   ```

3. Apply it to the running compositor without logging out:

   ```bash
   hyprctl setcursor Kurenai 24
   ```

4. If hyprcursor cannot load a theme, Hyprland falls back to Xcursor (it logs `Hyprcursor failed loading theme`). `cursor:enable_hyprcursor` is on by default; you do not need to set it.

**Build it from the SVGs yourself** (what the shell does). `kurenai-cursor-build` writes the hyprcursor source for you (a `manifest.hl`, and per shape a `meta.hl` with the hotspot, the extra names and the SVG files), runs `hyprcursor-util --create` on it and keeps the result. It does both formats in one go from any folder of SVGs:

```bash
kurenai-cursor-build --svg cursor/svg --shapes extras/cursor/shapes.tsv --out /tmp/Kurenai     # add --xcursor or --hyprcursor for one format only
cp -r /tmp/Kurenai ~/.local/share/icons/Kurenai
```

Changing the design: edit the drawings in `cursor/tools/shapes.py`, then `python3 cursor/tools/make_cursor.py templates` (rewrites `cursor/svg/` and the colour templates in `extras/cursor/`) and `... dist` (rebuilds `cursor/dist/Kurenai`). Hotspots are in a 32 x 32 grid there.

---

## 5. Check it

```bash
kurenai-ctl cursor-status          # theme folder, both formats, hook, size, follows-theme, tools, clashing settings
kurenai-ctl validate               # includes a cursor line
echo $XCURSOR_THEME $HYPRCURSOR_THEME      # in a NEW terminal after login: Kurenai Kurenai
hyprctl configerrors               # empty = the hook line is fine
```

| Symptom | Likely cause and fix |
|---|---|
| Default Adwaita arrow in some apps | They started before the variables were set. Log out and in. Flatpak: see section 3 step 5. |
| Hyprland shows the right cursor, an app does not | That app reads Xcursor: check `ls ~/.local/share/icons/Kurenai/cursors \| head`, then `echo $XCURSOR_THEME` in that app's environment. |
| `cursor-status` says "NOT made by KURENAI" | A folder named `Kurenai` that is not ours is already there. KURENAI never replaces it. Rename or move it, then run `enable-cursor` again. |
| Colours do not change with the wallpaper | `kurenai-ctl theme status` must say wallpaper colours ON, and `cursor-status` must say "follows theme yes" and which tools are missing. |
| Only one format changes colour | The other format's tool is missing (table in section 2); that format keeps its last build. |
| Invisible or flickering cursor on a hybrid NVIDIA laptop | Not the theme. Hyprland has an option for hardware cursors (`cursor:no_hardware_cursors`); try the other value. Not verified on your machine. |
| The cursor on the login screen (SDDM) is unchanged | Expected. KURENAI does not touch SDDM. |

## 6. What was tested, and what was not

Tested in a sandbox (an Ubuntu 26.04 chroot, not your machine):

- Both formats build from the same SVGs with the same script the shell runs; the shipped `cursor/dist/Kurenai` is that output.
- **Xcursor**: read back with the real `libXcursor`: all 89 names at all 5 sizes load, hotspots sit on the arrow tip / centre, the busy cursors have 10 frames, an unknown name returns nothing.
- **hyprcursor**: loaded with `libhyprcursor` 0.1.13: every one of Hyprland 0.57's 36 shape names, plus the legacy names, resolves (0 missing); `wait` and `progress` carry 10 frames.
- `kurenai-ctl`: 62 checks in a throwaway home (build, recolour from a palette, pinned accent, an unreadable palette refused, theme off, enable / disable with a backup and the previous cursor restored, a folder that is not ours left untouched, missing tools). The real `hyprcursor-util` ran for the hyprcursor half; `hyprctl` was a stand-in that records its calls.
- `kurenai-cursor.lua` is accepted by a real Hyprland 0.57 (`--verify-config`: "config ok"), and a deliberate typo in it is reported.
- From Hyprland's source: `hyprctl setcursor` builds a fresh hyprcursor manager each time, so a recoloured theme of the same name is re-read.

**Not** tested:

- Your machine, your Hyprland session, and a real login. The sandbox cannot start a compositor, so the `hyprland.start` step and a live `hyprctl setcursor` were not executed.
- How GTK, Qt, Electron, Firefox and Flatpak apps pick it up; that part follows the Xcursor convention and the Hyprland docs.
- Real wallpapers through matugen into the cursor: the palette was simulated with a `palette.json`.
- That Arch's `hyprcursor` package ships `hyprcursor-util` (inferred; check with `command -v hyprcursor-util`).
- Legacy hashed Xcursor names that very old toolkits use are not included; names in the alias list above are.

Drawn from scratch for this project; licence as the rest of KURENAI (MIT, see `LICENSE`).
