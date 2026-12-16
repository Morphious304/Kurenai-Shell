# KURENAI GRUB theme

A 1920×1080 boot menu in the shell's colours: ink panel, vermilion selector, cream text, one icon per kind of entry.
Six rows show at a time and the list scrolls (the Morph Recovery menu, for example).

| Entry | Icon (class GRUB looks up) |
|---|---|
| Arch Linux | `arch` (a peak with a doorway) |
| Advanced options | `kurenai-advanced` (stacked bars) |
| linux-lts entries | `kurenai-lts` (the peak with a clock) |
| linux entries | `kurenai-base` (the peak) |
| UEFI Firmware Settings | `kurenai-uefi` (a chip) |
| Morph Recovery and its rollback entries | `morph` (the peak inside a back arrow) |

The icons are drawn for this theme (`grub/src/icons.py`), not copies of the Arch logo.

## Install (needs root; changes /etc/default/grub and /boot/grub)
```
cd grub
./kurenai-grub status                  # read-only
sudo ./kurenai-grub install --dry-run  # prints the plan, changes nothing
sudo ./kurenai-grub install            # asks before it does anything
sudo ./kurenai-grub auto on            # optional, see "Icons and grub-mkconfig" below
```
`install` backs up `/etc/default/grub` and `/boot/grub/grub.cfg` into `/var/lib/kurenai-grub/`, copies the theme to
`/boot/grub/themes/kurenai/`, adds a marked block to `/etc/default/grub` (your own `GRUB_THEME`, `GRUB_BACKGROUND`,
`GRUB_GFXMODE` and `GRUB_GFXPAYLOAD_LINUX` lines are commented out, not deleted), regenerates `grub.cfg` into a temporary
file, checks it with `grub-script-check`, and only then replaces the real one. If any step fails it puts the files back.
It never runs `grub-install` and never touches the kernel entries, the EFI variables or `GRUB_DEFAULT`.

## Undo
`sudo ./kurenai-grub uninstall` removes the block (your lines come back), deletes the theme folder, turns `auto` off and
regenerates `grub.cfg`. If GRUB cannot find the theme at boot it simply shows its plain menu, so a broken theme cannot
stop the machine from booting.

## Icons and grub-mkconfig
GRUB picks an icon from the entry's `--class`. `grub-mkconfig` gives the "Advanced options" submenu and the
"UEFI Firmware Settings" entry **no class**, and gives every kernel entry the same classes, so by themselves they get no
icon (or the Arch one). `kurenai-grub classes` adds one extra class in front of the existing ones, by title:

| Title contains | Class added |
|---|---|
| `Advanced options for` (submenu) | `kurenai-advanced` |
| `linux-lts` | `kurenai-lts` |
| `with Linux linux` (not lts) | `kurenai-base` |
| `UEFI Firmware Settings` | `kurenai-uefi` |

Titles and ids are not changed, so `grub-reboot`, `grub-set-default` and Morph's `morph-recovery>…` paths keep working.
`install` does this once. A later `grub-mkconfig` (Morph runs it on every checkpoint) writes a fresh `grub.cfg` without the
classes; the menu still works, those entries just lose their icons. `sudo ./kurenai-grub auto on` installs a systemd path
unit that re-applies the classes whenever `/boot/grub/grub.cfg` changes; `auto off` removes it. Or run
`sudo ./kurenai-grub classes --apply` by hand. The title patterns match the English titles that `grub-mkconfig` writes
when its locale is English.

## Fonts
GRUB needs `.pf2` fonts and `grub-mkconfig` emits one `loadfont` line per `*.pf2` in the theme folder. The shipped
`.pf2` files are Noto Sans CJK JP (SIL OFL 1.1) and DejaVu Sans Mono (Bitstream Vera licence), converted with
`grub-mkfont`. They contain Latin text only: the kanji on the background are part of the picture.

## Make it yours (rebuild)
`grub/src/build.py` regenerates everything in `grub/kurenai/` (the layout itself is `grub/src/theme.txt`) (needs python-pillow, librsvg, grub, noto-fonts-cjk and
ttf-dejavu). The shipped background has no artwork (an ink ring). To put a wallpaper in:
```
python3 grub/src/build.py --art ~/Pictures/wallpaper.png --out /tmp/kurenai-art      # keep the output out of the repo
sudo ./kurenai-grub install --theme-dir /tmp/kurenai-art
```
`--art-x` moves the picture sideways (default −170 px). Do not commit or share a built background that contains someone
else's artwork. The theme's layout constants are in `build.py` (the right-hand panel starts at x=1190) and `theme.txt`.

Layout facts worth knowing if you edit `theme.txt`: GRUB shows `(height − 2·item_padding) / (item_height + item_spacing)`
rows, and the first row starts `item_padding` below `top`; the terminal font name must include the style
(`"Kurenai Mono Regular 18"`); only stock `gfxmenu` properties are used.

## Other resolutions
Only 1920×1080 is designed. `GRUB_GFXMODE="1920x1080,auto"` lets GRUB fall back to another mode, where GRUB
scales the background but not the menu positions. A 2560×1440 or 3840×2160 variant would need its own constants.

## What was checked
Real GRUB 2.12 (Debian build) booted in QEMU with OVMF (UEFI) at 1920×1080, using a `grub.cfg` that mirrors the
`10_linux`, `30_uefi-firmware` and Morph entry formats: main menu, Advanced, the Morph list with 18 entries (scrolls,
six rows), the countdown, the `e` editor and the `c` command line. `kurenai-grub` was tested in a fake root with a
stand-in `grub-mkconfig` and the real `grub-script-check` (install, repeat install, dry run, both failure paths,
`classes`, `auto`, uninstall restoring `/etc/default/grub` byte for byte).
**Not checked:** your real machine, the Arch build of GRUB (2.12 here, your menu header read 2:2.16-1 in the VM),
a real `grub-mkconfig` run with your kernels, the systemd path unit firing on a real regeneration, and Secure Boot
or a separate /boot setups.
