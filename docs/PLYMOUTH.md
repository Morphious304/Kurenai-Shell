# Plymouth: Tech A rings, passphrase as a pill

[Back to the README](../README.md)

The boot splash keeps the **Tech A** ring animation (adi1090x/plymouth-themes, GPL-3.0). When the disk asks for its
**LUKS passphrase**, a **pill** fades in under the rings: the prompt line centred above a capsule input with the round
紅 seal at its left end, one dot per typed character, and an "Enter to unlock" line under it. A wrong passphrase
replaces that line with the error. On Enter it disappears and the rings carry on. There is no box any more: the pill
is the only thing drawn, so it does not echo the GRUB screen.

The pill's colours can follow your wallpaper (the same matugen palette as the shell): see "Match the wallpaper" below.

![the pill in its states](img/plymouth-box-states.png)

## Install (try it in your VM first)

```bash
plymouth/kurenai-plymouth status                  # read-only: hooks, current theme, tech_a frames
plymouth/kurenai-plymouth install --dry-run       # shows the plan, changes nothing
sudo plymouth/kurenai-plymouth install            # asks once, then does it
```

What `install` does, in order: copies the theme to `/usr/share/plymouth/themes/kurenai_tech/` (the 166 ring frames
come from **your** installed `tech_a`, not from this repo); saves your initramfs images to `/var/lib/kurenai-plymouth/`;
sets `kurenai_tech` as the default theme; runs `mkinitcpio -P`. If any step fails it sets your old theme back and
restores the saved images. It never edits `/etc/mkinitcpio.conf`: if `plymouth` is not in `HOOKS` (after `systemd`),
it stops and tells you.

`--no-rebuild` skips the `mkinitcpio -P` (run it yourself later). `--frames-from DIR` takes the ring frames from
another folder.

## Your own logo in the middle of the rings

`install` looks for `archlinux-logo.png` in your installed `tech_a` and draws it centred in the rings (shrunk to fit
200 px if larger). Use `--logo FILE` for another PNG, or `--no-logo`. The box sits below the rings, so the logo and
the box never overlap. It is drawn still: if your edited `tech_a.script` animates the logo (pulse, fade), that is not
carried over. Checked with your actual `tech_a` folder (frames, `archlinux-logo.png`, script): same rings, same logo, same centre as your current boot screen, plus the box. `archlinux-logon.png` (the blue one) is not used by your script and is ignored unless you pass `--logo`.

## Match the wallpaper (matugen)

Plymouth runs inside the initramfs, before your session exists: it cannot run matugen or read `~/.config`. So the
colours are **baked in** with one command, and they only change when you run it:

```bash
plymouth/kurenai-plymouth sync-colors --dry-run   # shows the colours and the plan; changes nothing, no root
sudo plymouth/kurenai-plymouth sync-colors        # asks once, then redraws the pill and rebuilds the initramfs
sudo plymouth/kurenai-plymouth sync-colors --reset  # back to the built-in KURENAI colours
```

- It reads `~/.local/share/kurenai/palette.json`, the file `kurenai-ctl theme-apply` writes from your wallpaper (turn
  wallpaper colours on first: `kurenai-ctl theme on`). Under `sudo` it finds the real user's file through `$SUDO_USER`.
  `--from FILE` uses another palette file. If wallpaper colours are off, or the file is unreadable, you get the
  built-in colours (it says so).
- It follows the same **accent** setting as the shell: with "keep my vermilion accent" the outline, seal and dots stay
  vermilion and only the panel and text follow the wallpaper.
- Colours used: panel = `bg`, outline, seal and dots = `accent`, seal glyph = `inkOnAccent`, prompt = `text`, hint =
  `text2`. The error line is a fixed red (`#FF6B5C`), so a wrong passphrase never looks like the accent.
- **Contrast floor.** Text must reach 7:1 against the panel, the hint and error 4.5:1, and the outline and dots 3:1;
  if a palette is below that, the colour is moved toward white or black until it passes (it prints a note). The seal
  glyph switches between dark and light ink the same way.
- It needs `python3` (standard library only, no Pillow) and root, because it writes to `/usr/share/plymouth` and
  rebuilds the initramfs. It **skips both when nothing would change**, so running it twice does nothing the second time.
  Before changing anything it saves the five pill images and the theme script to `/var/lib/kurenai-plymouth/colors-<time>/`
  and your initramfs images as `install` does; if `mkinitcpio` fails it puts the old files and images back.
- It is never automatic. Between runs the boot screen keeps the colours of the last sync (`kurenai-plymouth status`
  shows when that was).

![the pill in different palettes](img/plymouth-pill-colours.png)

*(Those palettes were made with a Python port of the Material You algorithm, not with matugen itself; real wallpapers
give other colours.)*

## Go back

```bash
sudo plymouth/kurenai-plymouth uninstall          # sets the previous theme (tech_a) back, rebuilds, removes the folder
```

If a boot ever shows no prompt: at GRUB press **e**, delete the word `splash` from the `linux` line, press **Ctrl+x**.
You get the plain text passphrase prompt. Saved initramfs images are in `/var/lib/kurenai-plymouth/initramfs-*/`.

## What was checked, and what was not

| Checked | How |
|---|---|
| The theme script runs in the **real Plymouth script engine** (Ubuntu build of Plymouth 24.004, X11 renderer in a virtual display): rings, the pill with typed dots (keystrokes sent to the window), a 46-character passphrase kept inside the capsule, the error line centred under it, and four palettes (built-in, teal, indigo, teal with vermilion pinned) | screenshots in `docs/img/` are from that run |
| `kurenai-plymouth` status / install / dry-run / rollback / uninstall | 28 checks in a fake root with stand-in `plymouth-set-default-theme` and `mkinitcpio` |
| `sync-colors`: dry run, recolour, no-op second run, rollback when `mkinitcpio` fails, `--reset` gives the shipped files back byte for byte, palette off / unreadable / missing, pinned accent (pixel checked) | 30 checks in the same fake root |

**Not checked:** matugen itself (palettes in the screenshots come from a port of the same algorithm), a real wallpaper-to-boot run of `sync-colors` on your machine, a real initramfs, `sd-encrypt` and `systemd-ask-password` driving Plymouth, Arch's Plymouth build,
the fonts that exist inside your initramfs (the theme asks for "Sans"; if it is missing the text may look different),
the fade at real boot speed, and a real boot. That is why the VM comes first.

Rebuild the artwork with `python3 plymouth/src/boxgen.py --defaults --out plymouth/kurenai_tech` (the shell colours; standard library only). `plymouth/src/build.py` does the same.
