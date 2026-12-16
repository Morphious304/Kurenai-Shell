# fastfetch (Kasane)

[Back to the README](../README.md)

## What it is
A fastfetch config in the KURENAI colours, plus the Arch logo as real text art. The rows and their order are the usual ones:
title, system, desktop, hardware, local IP, then the colour dots. Each section sits in its own rounded box, and its name
(with the kanji) is a slim pill set into the top edge of the box.

| Section | Kanji | Colour |
|---|---|---|
| SYSTEM (OS, kernel, packages, shell, uptime, date) | 環境 | vermilion `#F04436` |
| DESKTOP (WM, theme, icons, fonts, cursor, terminal) | 画面 | teal `#70A6A0` |
| HARDWARE (host, CPU, GPU, memory, swap, display, battery, disks) | 機械 | amber `#F0A333` |
| NETWORK (local IP) | 回線 | rose `#C98DB5` |

Values are bone `#F4E8BE`, keys ivory. Memory, swap and battery show plain numbers, coloured by how full they are.
Rows that your machine does not have (no DE, no power adapter) are simply not shown.

## Needs
- fastfetch (any recent version; it was written against the source of the current one).
- A Nerd Font in the terminal, for the icons and the pill ends. The shell already asks for JetBrains Mono Nerd.
- A terminal about 140 columns wide. The widest line (Fonts) is long; a narrower window wraps it.

## Install and undo
```
fastfetch/kurenai-fastfetch status
fastfetch/kurenai-fastfetch install      # saves your config.jsonc as config.jsonc.kurenai-backup first
fastfetch/kurenai-fastfetch uninstall    # puts it back
```
The same step is in the installer as "fastfetch look" (Look group, off until you tick it); after that the command is
`kurenai-fastfetch` anywhere. It only writes `~/.config/fastfetch/config.jsonc` and `kurenai-logo.txt`. No root, no network.
If it will not install it says why and changes nothing.

## The logo
`kurenai-logo.txt` is braille characters with fastfetch colour placeholders: `$1` the triangle, `$4` its shaded base,
`$2` the figure, `$3` the small "A". The `logo.color` block in the config fills them in. It is a fastfetch `file` logo, so
no image protocol is needed; kitty draws braille itself.

Make another one from a PNG (needs Pillow and numpy):
```
python3 -I fastfetch/src/logo.py YOUR.png --cols 64 --out fastfetch/kurenai-logo.txt --preview preview.png
```
`--cols 56` and `--cols 64` get a hand-drawn face (closed eye, smile), because at that size the face is only about 10x10
dots and the PNG's thin gaps vanish in a plain downscale. Other widths use the plain downscale. The dark outline dots of the
PNG are dropped on purpose; they are invisible on a dark terminal.

## Things that had to be fixed (so they stay fixed)
- Newer fastfetch renamed the bar settings: `display.bar.charElapsed` is now `char.elapsed`, `charTotal` is `char.total`,
  `borderLeft` is `border.left`, `borderRight` is `border.right`. The config uses the new names. (If your fastfetch is older and
  complains about them, tell me the version.)
- The Packages row is part of the config (apk disabled, as in the stock setup).
- Memory, swap and battery are plain numbers, not bars, like the stock setup.
- The public-IP row is not in the config: that module makes a web request. Add `{"type": "publicip"}` to `modules` if you want it.
- The installer step copies the files, checks each copy against its source, and prints where they went.

## Other looks
`fastfetch/src/gen.py` builds the config from a small table and still contains the four earlier looks (Shoji, Pills, Ledger,
Sumi). `python3 -I fastfetch/src/gen.py fastfetch final A` writes one of them as `config.jsonc` (A Shoji, B Pills, C Ledger,
D Sumi, E Kasane = the shipped one). It is a convenience only; the config is plain JSON with comments, so editing it by hand is fine.

## What was checked
- The config parses, and every key in it was looked up in fastfetch's own source code (including the four renames above).
- The deploy step, `install`, a second `install`, `status` and `uninstall` run correctly in a fake home folder.
- The look was checked as a drawn mockup. **Not run through a real fastfetch**: the logo colours and the pill and box characters
  follow the source but were never printed by it. If a row looks wrong, `fastfetch --config ~/.config/fastfetch/config.jsonc`
  prints any config error, and `kurenai-fastfetch uninstall` puts your old config back.
