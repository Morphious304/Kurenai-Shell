#!/usr/bin/env python3
"""Turn the logo PNG (Arch triangle + sitting figure) into braille text art for a fastfetch `file` logo.

  python3 logo.py IMAGE.png [--cols 52] [--out kurenai-logo.txt] [--preview preview.png]

Each cell is a braille character (2x4 dots). Every cell gets one colour class, written as a fastfetch colour
placeholder in the output file:
  $1 the big triangle        $2 the figure        $3 the small "A" in its hands
  $4 the triangle's lower, shaded third (optional second tone)
fastfetch fills $1..$9 from "logo": {"color": {"1": "38;2;R;G;B", ...}} (documented in the fastfetch wiki, Logo options).
Needs Pillow and numpy. Reads the image only; writes only the two output files.
"""
import argparse, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

def classes(img):
    a = np.array(img.convert("RGBA")).astype(int)
    rgb, op = a[..., :3], a[..., 3] > 40
    lum = rgb.mean(axis=2)
    cyan = op & (rgb[..., 2] > 150) & (rgb[..., 0] < 120)
    H, W = op.shape
    yy, xx = np.mgrid[0:H, 0:W]
    # the small A: cyan pixels inside the figure's hands (between the triangle's arms, low in the picture)
    seal = cyan & (yy > 0.63 * H) & (xx > 0.38 * W) & (xx < 0.62 * W)
    tri = cyan & ~seal
    fig = op & ~cyan & (lum > 100)          # lit dots only; the dark outline dots vanish on a dark terminal anyway
    feat = face_features(fig, op, H, W)
    return tri, fig | skin_fill(fig, H, W), seal, feat

# The face (closed eye, mouth) is drawn in the PNG as *gaps* in the pale skin dots. A plain downscale averages those
# thin gaps away, so find them explicitly and force them dark afterwards.  Box = fractions of the 600x600 original.
FACE = (276 / 600, 352 / 600, 326 / 600, 397 / 600)      # x0, y0, x1, y1

def _box(H, W):
    m = np.zeros((H, W), bool)
    x0, y0, x1, y1 = FACE
    m[int(y0 * H):int(y1 * H), int(x0 * W):int(x1 * W)] = True
    return m

def _close(m, n):
    i = Image.fromarray((m * 255).astype("uint8"))
    return np.array(i.filter(ImageFilter.MaxFilter(n)).filter(ImageFilter.MinFilter(n))) > 0

def skin_fill(fig, H, W):
    b = _box(H, W)
    return _close(fig & b, 5) & b

def face_features(fig, op, H, W):
    return skin_fill(fig, H, W) & ~fig & ~op

FEAT_THR = 0.25
# At 56 columns the whole face is only ~9x9 dots, too few for the downscaler to keep the closed eye and the smile
# (they are 1-2 px gaps in the PNG).  So for --cols 56 the face is hand-drawn on the dot grid, placed where the PNG's
# face is.  # = lit skin dot, . = dark (the eye arch and the smile).  Other widths use the generic downscale above.
FACE_DOTS = {
    112: (52, 66, [          # --cols 56
        "...####..",
        "..#######",
        ".########",
        ".#####.##",
        ".####.#.#",
        ".########",
        ".#.####.#",
        ".##....##",
        "..#####..",
    ]),
    128: (59, 75, [          # --cols 64: a little wider, more face: arched closed eye, tiny left eye, open smile
        "....######.",
        "...########",
        "...###...##",
        "..###.###.#",
        ".#.########",
        "###########",
        "##.#####.##",
        ".##.....##.",
        "..#######..",
        "....####...",
    ]),
}
BRAILLE_BIT = [[0x01, 0x08], [0x02, 0x10], [0x04, 0x20], [0x40, 0x80]]   # [row][col] of the 2x4 dot grid

def convert(img, cols, thr):
    tri, fig, seal, feat = classes(img)
    H, W = tri.shape
    rows = int(round(cols * (H / W) / 2))          # a cell is about twice as tall as wide
    dw, dh = cols * 2, rows * 4                    # dot grid
    def cover(m):
        im = Image.fromarray((m * 255).astype("uint8")).resize((dw, dh), Image.BOX)
        return np.array(im) / 255.0
    ct, cf, cs, cx = cover(tri), cover(fig), cover(seal), cover(feat)
    cf = np.where(cx >= FEAT_THR, 0.0, cf)       # eye / mouth gaps stay dark
    if dw == dh and dw in FACE_DOTS:              # --cols 56 or 64: hand-drawn face (see FACE_DOTS)
        fx, fy, bm = FACE_DOTS[dw]
        for j, rowbits in enumerate(bm):
            for i, ch in enumerate(rowbits):
                ct[fy + j, fx + i] = 0; cs[fy + j, fx + i] = 0
                cf[fy + j, fx + i] = 1.0 if ch == "#" else 0.0
    ink = {1: ct, 2: cf, 3: cs}
    out, cls = [], []
    for r in range(rows):
        line, cl = [], []
        for c in range(cols):
            bits, votes = 0, {1: 0, 2: 0, 3: 0}
            for dy in range(4):
                for dx in range(2):
                    y, x = r * 4 + dy, c * 2 + dx
                    best = max(ink, key=lambda k: ink[k][y, x])
                    if ink[best][y, x] >= thr:
                        bits |= BRAILLE_BIT[dy][dx]; votes[best] += 1
            if bits == 0:
                line.append(" "); cl.append(0)
            else:
                line.append(chr(0x2800 + bits)); cl.append(max(votes, key=votes.get))
        out.append(line); cls.append(cl)
    return out, cls

def trim(chars, cls):
    keep = [i for i, l in enumerate(chars) if any(ch != " " for ch in l)]
    chars, cls = chars[keep[0]:keep[-1] + 1], cls[keep[0]:keep[-1] + 1]
    cs = [j for j in range(len(chars[0])) if any(l[j] != " " for l in chars)]
    return [l[cs[0]:cs[-1] + 1] for l in chars], [l[cs[0]:cs[-1] + 1] for l in cls]

def tone(row, rows, shade_from):
    return 4 if row >= int(rows * shade_from) else 1

def write_file(chars, cls, path, shade_from):
    rows = len(chars)
    lines = []
    for r, (cl, ch) in enumerate(zip(cls, chars)):
        s, cur = "", None
        for c, k in zip(cl, ch):
            col = 0 if k == " " else (tone(r, rows, shade_from) if c == 1 else c)
            if k != " " and col != cur:
                s += f"${col}"; cur = col
            s += k
        lines.append(s.rstrip())
    open(path, "w", encoding="utf-8").write("\n".join(lines) + "\n")

def preview(chars, cls, path, colors, shade_from, bg=(26, 26, 25), cw=14, chh=28):
    """Draw each braille dot as a small circle (what kitty and other terminals that draw braille themselves show)."""
    rows = len(chars)
    im = Image.new("RGB", (len(chars[0]) * cw + 40, rows * chh + 40), bg)
    d = ImageDraw.Draw(im)
    rad = cw / 4.2
    for r, (cl, ch) in enumerate(zip(cls, chars)):
        for c, (k, ci) in enumerate(zip(ch, cl)):
            if k == " ": continue
            bits = ord(k) - 0x2800
            col = colors[tone(r, rows, shade_from) if ci == 1 else ci]
            for dy in range(4):
                for dx in range(2):
                    if bits & BRAILLE_BIT[dy][dx]:
                        x = 20 + c * cw + (dx + 0.5) * cw / 2
                        y = 20 + r * chh + (dy + 0.5) * chh / 4
                        d.ellipse((x - rad, y - rad, x + rad, y + rad), fill=col)
    im.save(path)

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("image"); ap.add_argument("--cols", type=int, default=52)
    ap.add_argument("--thr", type=float, default=0.30)
    ap.add_argument("--shade-from", type=float, default=0.55)
    ap.add_argument("--out"); ap.add_argument("--preview")
    a = ap.parse_args()
    ch, cl = trim(*convert(Image.open(a.image), a.cols, a.thr))
    if a.out: write_file(ch, cl, a.out, a.shade_from)
    if a.preview:
        palette = {1: (240, 68, 54), 2: (244, 232, 190), 3: (112, 166, 160), 4: (184, 40, 30)}
        preview(ch, cl, a.preview, palette, a.shade_from)
    print(f"{len(ch[0])} columns x {len(ch)} rows", file=sys.stderr)
