#!/usr/bin/env python3
"""Builds grub/kurenai/ (background, icons, selector, scrollbar, fonts) from the KURENAI tokens.
Needs: python3-pillow, rsvg-convert, grub-mkfont, Noto Sans/Serif CJK. Not needed to INSTALL the theme: the output is shipped.
Usage: build.py [--art picture.png] [--out DIR]    (--art is optional; the shipped background has no artwork)"""
import argparse, pathlib, subprocess, sys
from PIL import Image, ImageDraw, ImageFont, ImageChops

ap = argparse.ArgumentParser(); ap.add_argument("--art"); ap.add_argument("--out", default=str(pathlib.Path(__file__).resolve().parent.parent / "kurenai"))
ap.add_argument("--art-x", type=int, default=-170, help="horizontal offset of the artwork (default -170)")
a = ap.parse_args(); OUT = pathlib.Path(a.out); OUT.mkdir(parents=True, exist_ok=True)
HERE = pathlib.Path(__file__).resolve().parent

# ---- tokens (same as the shell: Theme.qml) ----
BG, PANEL, CREAM, MUTED = (36, 36, 36), (26, 26, 25), (244, 232, 190), (168, 163, 147)
ACCENT, DEEP = (240, 68, 54), (184, 40, 30)
W, H = 1920, 1080
MENU_X = 1190                                   # left edge of the right-hand panel

def font(path, size, idx=0): return ImageFont.truetype(path, size, index=idx)
NOTO = "/usr/share/fonts/opentype/noto"
def find_idx(path):                              # JP face inside the .ttc
    for i in range(8):
        try:
            f = ImageFont.truetype(path, 20, index=i)
            if "JP" in " ".join(f.getname()): return i
        except Exception: break
    return 0
SERIF = f"{NOTO}/NotoSerifCJK-Bold.ttc"; SANS = f"{NOTO}/NotoSansCJK-Regular.ttc"; SANSB = f"{NOTO}/NotoSansCJK-Bold.ttc"

# ---- background ----
img = Image.new("RGB", (W, H), BG)
if a.art:
    art = Image.open(a.art).convert("RGB").resize((W, H), Image.LANCZOS)
    img.paste(art, (a.art_x, 0))
    if a.art_x > 0: img.paste(Image.new("RGB", (a.art_x, H), BG), (0, 0))
else:                                            # no artwork: a quiet ink ring instead
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse((220, 90, 1100, 970), outline=(240, 68, 54, 34), width=30)
# fade into the menu panel
fade = Image.new("L", (W, 1))
for x in range(W):
    t = 0 if x < 1000 else (x - 1000) / 260 * 0.93 if x < 1260 else 0.93 + (x - 1260) / (W - 1260) * 0.07
    fade.putpixel((x, 0), int(255 * min(t, 1)))
fade = fade.resize((W, H))
img = Image.composite(Image.new("RGB", (W, H), PANEL), img, fade)
d = ImageDraw.Draw(img)
X0 = MENU_X + 24                                # the selector starts here (GRUB draws it at menu left + 24)
d.text((X0, 140), "紅", font=font(SERIF, 84, find_idx(SERIF)), fill=CREAM)
x = X0 + 4
for ch in "KURENAI":
    d.text((x, 252), ch, font=font(SANS, 20, find_idx(SANS)), fill=MUTED); x += 28
d.line((X0, 296, X0 + 640, 296), fill=(66, 63, 56), width=1)
d.line((X0, 752, X0 + 640, 752), fill=(66, 63, 56), width=1)
img.save(OUT / "background.png", optimize=True)

# ---- selector (9-slice): deep vermilion bar with a brighter 6 px edge on the left ----
def solid(name, w, h, col): Image.new("RGB", (w, h), col).save(OUT / name)
for n, (w, h, c) in {"select_c": (4, 4, DEEP), "select_n": (4, 1, DEEP), "select_s": (4, 1, DEEP), "select_e": (1, 4, DEEP),
                     "select_w": (6, 4, ACCENT), "select_nw": (6, 1, ACCENT), "select_sw": (6, 1, ACCENT),
                     "select_ne": (1, 1, DEEP), "select_se": (1, 1, DEEP)}.items(): solid(n + ".png", w, h, c)
# ---- scrollbar ----
for n, c in {"scroll_frame_c": (52, 50, 46), "scroll_thumb_c": ACCENT}.items(): solid(n + ".png", 8, 8, c)
for pre, c in (("scroll_frame_", (52, 50, 46)), ("scroll_thumb_", ACCENT)):
    for e in ("n", "s", "e", "w", "ne", "nw", "se", "sw"): solid(f"{pre}{e}.png", 8 if e in "ns" else 1, 1 if e in "ns" else 8, c) if len(e) == 1 else solid(f"{pre}{e}.png", 1, 1, c)
# ---- progress bar (countdown) ----
Image.new("RGB", (8, 3), (52, 50, 46)).save(OUT / "progress_bar_c.png"); Image.new("RGB", (8, 3), ACCENT).save(OUT / "progress_highlight_c.png")
# ---- terminal (the c / e screens) ----
for e in ("c", "n", "s", "e", "w", "ne", "nw", "se", "sw"): solid(f"terminal_box_{e}.png", 4, 4, PANEL)

# ---- icons ----
subprocess.run([sys.executable, str(HERE / "icons.py"), str(OUT / "icons"), "40"], check=True)

# ---- fonts (.pf2) ----
for name, path, size, style in (("Kurenai Sans", SANS, 22, "Regular"), ("Kurenai Sans", SANS, 18, "Regular")):
    pf = OUT / f"kurenai-{style.lower()}-{size}.pf2"
    cmd = ["grub-mkfont", "-s", str(size), "-n", name, "-r", "0x20-0x7e,0xa0-0x17f,0x2022-0x2022,0x2191-0x2191,0x2193-0x2193", "-i", str(find_idx(path)), "-o", str(pf), path]
    subprocess.run(cmd, check=True)
subprocess.run(["grub-mkfont", "-s", "18", "-n", "Kurenai Mono", "-r", "0x20-0x7e,0xa0-0x17f,0x2190-0x2193,0x2500-0x257f,0x25b2-0x25bc", "-o", str(OUT / "kurenai-mono-18.pf2"),
                "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"], check=True)
import shutil; shutil.copy(HERE / "theme.txt", OUT / "theme.txt")      # the layout lives in src/theme.txt
print("built", OUT)
