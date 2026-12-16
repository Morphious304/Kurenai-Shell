#!/usr/bin/env python3
"""KURENAI Plymouth theme: draws the little images of the passphrase "pill" (capsule ends, middle strip, seal, dot)
in the colours of a palette, and writes the matching text colours into the theme script.

Standard library only (no Pillow), so `kurenai-plymouth sync-colors` can run it on any Arch install that has python3.

  boxgen.py --defaults --out DIR                 the built-in KURENAI colours (what the repo ships)
  boxgen.py --palette ~/.local/share/kurenai/palette.json --out DIR
                                                 colours from the shell's matugen palette (kurenai-ctl theme-apply)

Writes into DIR: capl.png capm.png capr.png seal.png bullet.png, and rewrites the block between the
"COLORS-BEGIN" and "COLORS-END" lines of DIR/kurenai_tech.script when that file exists.
Output is deterministic (same palette -> same bytes), so callers can compare files to see if anything changed.
The seal's glyph (紅) is stored below as a 40x40 alpha mask made once from Noto Serif CJK JP Bold; nothing reads fonts here.
"""
import argparse, base64, json, math, pathlib, re, struct, sys, zlib

# built-in colours = the shell tokens
DEFAULT = {"bg": (26, 26, 25), "accent": (240, 68, 54), "ink": (26, 26, 25),
           "text": (244, 232, 190), "hint": (168, 163, 147), "error": (255, 107, 92)}
VERMILION, VERMILION_INK = (240, 68, 54), (26, 26, 25)

# 40x40 alpha mask of the character 紅 (zlib, base64)
GLYPH = zlib.decompress(base64.b64decode("eNpjYBgF1AKMRCtkZiRGHxu68UzYVLEwtB0Ik2FiZIYBBl4GZixWMjFd+v9/CjdCyvGWM1artX78rwRSrsFBwd5OTj6x3/7/r2JiQnOKuCND1f8SpjPNWmkVFWW7/v/fU16cmZeC5kJGJoGz5x8kMST+/39XG8jP/Ps3B6tXmRjU//1JZjjz94MOMxsHSznQShYOFhZmLL6d/v+u27//4UA/sjCU/v9fAaSwAGYmo5fTtv1vZiCgjpGFhd/lf43KPmsGJnzqQOBSJ4PQo/8pwHjBpY6RQb69f/v/A7ePbfj3V4cRjzrRf///f/r/31Xy//9MBtz2MjPMn2kR8uevPcOxe6pMuNUxMgqY8Dj9/9WWwsDOgN8fT75d/fMv/vMWTmZWPOYxiH74P/fXf9Mp/5fh8S/Qfcb/z7r//28a+vOvHswfjNgSaez/aNP//630//+3RPiXEVPd8leMbv//u3At62dlYyr7/7+SCZQK0NMVA+9LHwav//89IPyc37/zGRiWrGZBM5GJwTKPgcHt9x83ZlsbS1vLOf//L7Ls+P//pg4jRl5iZfD5/9+RuaWnu7u7Bwi6J3e3T/PCyHPAnKDZG85BdKHAzIIMmLCnQeYhW+YBAL/pvH0="))

# ------------------------------------------------------------------ colours
def _hex(s):
    m = re.fullmatch(r"#([0-9A-Fa-f]{6})", s.strip()) if isinstance(s, str) else None
    return tuple(int(m.group(1)[i:i + 2], 16) for i in (0, 2, 4)) if m else None
def _lum(c):
    f = lambda v: v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (f(v / 255) for v in c); return 0.2126 * r + 0.7152 * g + 0.0722 * b
def contrast(a, b):
    la, lb = sorted((_lum(a), _lum(b)), reverse=True); return (la + 0.05) / (lb + 0.05)
def _mix(a, b, t): return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))

def ensure(fg, bg, want, notes, name):
    """Move fg toward white or black (whichever helps) until it reaches the contrast 'want' against bg."""
    if contrast(fg, bg) >= want: return fg
    target = (255, 255, 255) if _lum(bg) < 0.4 else (0, 0, 0)
    for step in range(1, 21):
        c = _mix(fg, target, step / 20)
        if contrast(c, bg) >= want: notes.append(f"{name}: adjusted for contrast (>= {want})"); return c
    notes.append(f"{name}: could not reach contrast {want}"); return target

def palette_colours(path, notes):
    """Read the shell's palette.json (written by kurenai-ctl theme-apply). Anything missing or odd falls back to the built-in colour."""
    c = dict(DEFAULT)
    if path is None: return c
    try: p = json.load(open(path))
    except Exception as e:
        notes.append(f"palette not readable ({e.__class__.__name__}); using the built-in colours"); return c
    if not isinstance(p, dict) or not p.get("enabled"):
        notes.append("wallpaper colours are off in the palette; using the built-in colours"); return c
    col = p.get("colors") if isinstance(p.get("colors"), dict) else {}
    for key, src in (("bg", "bg"), ("accent", "accent"), ("ink", "inkOnAccent"), ("text", "text"), ("hint", "text2"), ("error", "error")):
        v = _hex(col.get(src, ""))
        if v: c[key] = v
    if p.get("pinAccent"):                       # "keep my vermilion accent" in kurenai-ctl
        c["accent"], c["ink"] = VERMILION, VERMILION_INK
    return c

def finish(c, notes):
    c = dict(c)
    c["text"] = ensure(c["text"], c["bg"], 7.0, notes, "text")
    c["hint"] = ensure(c["hint"], c["bg"], 4.5, notes, "hint")
    c["error"] = ensure(c["error"], c["bg"], 4.5, notes, "error")
    c["accent"] = ensure(c["accent"], c["bg"], 3.0, notes, "accent (outline and dots)")
    # the glyph on the seal: dark or light ink, whichever reads better on the accent
    if contrast(c["ink"], c["accent"]) < 4.5:
        c["ink"] = (0, 0, 0) if contrast((0, 0, 0), c["accent"]) >= contrast((255, 255, 255), c["accent"]) else (255, 255, 255)
        notes.append("seal ink: switched for contrast")
    return c

# ------------------------------------------------------------------ tiny PNG writer and shape sampler
def write_png(path, w, h, rows):
    raw = b"".join(b"\x00" + bytes(v for px in row for v in px) for row in rows)
    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    pathlib.Path(path).write_bytes(data)

def render(path, w, h, sample, x0=0, ss=4):
    """sample(x, y) -> (r, g, b) or None for transparent, at sub-pixel positions; x0 shifts the window. Antialiased by ss*ss samples."""
    rows = []
    for y in range(h):
        row = []
        for x in range(w):
            r = g = b = n = 0
            for j in range(ss):
                for i in range(ss):
                    v = sample(x0 + x + (i + .5) / ss, y + (j + .5) / ss, x, y)
                    if v: r += v[0]; g += v[1]; b += v[2]; n += 1
            row.append((round(r / n), round(g / n), round(b / n), round(255 * n / (ss * ss))) if n else (0, 0, 0, 0))
        rows.append(row)
    write_png(path, w, h, rows)

# ------------------------------------------------------------------ the pieces
CAP_W, CAP_H, MID_W, LINE = 30, 60, 4, 1.5          # capsule: two 30px ends and a 4px strip that the theme stretches
def capsule(c):
    W, H, r = CAP_W * 2 + MID_W, CAP_H, CAP_H / 2
    def f(x, y, *_):
        cx = min(max(x, r), W - r); d = math.hypot(x - cx, y - H / 2)
        if d > r: return None
        return c["accent"] if d > r - LINE else c["bg"]
    return f, W, H

def seal(c):
    sz = 40
    def f(x, y, px, py):
        if math.hypot(x - sz / 2, y - sz / 2) > sz / 2: return None
        m = GLYPH[py * sz + px] / 255
        return _mix(c["accent"], c["ink"], m)
    return f, sz

def bullet(c):
    def f(x, y, *_): return c["accent"] if math.hypot(x - 8, y - 8) <= 6 else None
    return f

def fmt(c): return "[" + ", ".join(f"{v / 255:.3f}" for v in c) + "]"
BLOCK = re.compile(r"(//-+ COLORS-BEGIN[^\n]*\n)(.*?)(//-+ COLORS-END)", re.S)
def write_script_colours(script, c):
    s = pathlib.Path(script).read_text()
    new = (f"global.TEXT = {fmt(c['text'])};\nglobal.HINT = {fmt(c['hint'])};\nglobal.ERR = {fmt(c['error'])};\n")
    if not BLOCK.search(s): raise SystemExit(f"{script}: no COLORS-BEGIN / COLORS-END block")
    pathlib.Path(script).write_text(BLOCK.sub(lambda m: m.group(1) + new + m.group(3), s, count=1))

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--defaults", action="store_true"); g.add_argument("--palette")
    ap.add_argument("--out", required=True); a = ap.parse_args()
    out = pathlib.Path(a.out); out.mkdir(parents=True, exist_ok=True)
    notes = []; c = finish(palette_colours(None if a.defaults else a.palette, notes), notes)
    f, W, H = capsule(c)
    render(out / "capl.png", CAP_W, H, f, 0); render(out / "capm.png", MID_W, H, f, CAP_W); render(out / "capr.png", CAP_W, H, f, CAP_W + MID_W)
    sf, sz = seal(c); render(out / "seal.png", sz, sz, sf, 0)
    render(out / "bullet.png", 16, 16, bullet(c), 0)
    if (out / "kurenai_tech.script").exists(): write_script_colours(out / "kurenai_tech.script", c)
    hx = lambda v: "#%02X%02X%02X" % v
    print("colours: " + "  ".join(f"{k} {hx(v)}" for k, v in c.items()))
    for n in notes: print("note: " + n, file=sys.stderr)

if __name__ == "__main__": main()
