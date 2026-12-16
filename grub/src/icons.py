#!/usr/bin/env python3
"""Draws the KURENAI GRUB icons (original geometry, one colour: cream) and renders them with rsvg-convert."""
import math, subprocess, sys, pathlib
CREAM = "#F4E8BE"
OUT = pathlib.Path(sys.argv[1]); SIZE = int(sys.argv[2]) if len(sys.argv) > 2 else 40
OUT.mkdir(parents=True, exist_ok=True)

# "gate on a peak": a tall triangle with a small arched doorway cut out of the base
def mark(tx=0, ty=0, s=1.0, extra=""):
    return (f'<g transform="translate({tx} {ty}) scale({s})" {extra}>'
            f'<path fill="{CREAM}" fill-rule="evenodd" d="M32 5 L59 58 L5 58 Z M25 58 V47 A7 7 0 0 1 39 47 V58 Z"/></g>')

def svg(body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">'
            f'<defs>{defs}</defs>{body}</svg>')

def arc(cx, cy, r, a0, a1):          # degrees, clockwise in screen space
    p = lambda a: (cx + r*math.cos(math.radians(a)), cy + r*math.sin(math.radians(a)))
    (x0, y0), (x1, y1) = p(a0), p(a1)
    large = 1 if (a1 - a0) % 360 > 180 else 0
    return f"M{x0:.2f} {y0:.2f} A{r} {r} 0 {large} 1 {x1:.2f} {y1:.2f}"

icons = {}
icons["arch"] = svg(mark())
icons["base"] = icons["arch"]

# lts: the mark with a clock badge knocked out of its lower right
badge = (f'<circle cx="47" cy="47" r="12.5" fill="none" stroke="{CREAM}" stroke-width="4"/>'
         f'<path d="M47 40 V47 L52 50" fill="none" stroke="{CREAM}" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>')
icons["lts"] = svg(
    '<mask id="m"><rect width="64" height="64" fill="white"/><circle cx="47" cy="47" r="17" fill="black"/></mask>'
    + mark(extra='mask="url(#m)"') + badge)

# advanced: three stacked bars (a list that goes deeper)
bars = "".join(f'<rect x="{x}" y="{y}" width="{w}" height="9" rx="2" fill="{CREAM}"/>'
               for x, y, w in ((8, 11, 48), (14, 27, 42), (20, 43, 36)))
icons["advanced"] = svg(bars)

# uefi: a chip, pins on all four sides
pins = ""
for i in (22, 32, 42):
    pins += (f'<path d="M{i} 6 V15 M{i} 49 V58 M6 {i} H15 M49 {i} H58" stroke="{CREAM}" stroke-width="4" stroke-linecap="square"/>')
icons["uefi"] = svg(f'<rect x="15" y="15" width="34" height="34" rx="4" fill="none" stroke="{CREAM}" stroke-width="4.5"/>'
                    f'<rect x="25" y="25" width="14" height="14" rx="2" fill="{CREAM}"/>{pins}')

# morph (rollback): the mark inside a counter-clockwise arrow that is open at the top left
ring = f'<path d="{arc(32, 32, 27, 262, 262 + 290)}" fill="none" stroke="{CREAM}" stroke-width="5" stroke-linecap="butt"/>'
# arrow head at the START of the arc (angle 262 deg = near the top), pointing counter-clockwise
hx, hy = 32 + 27*math.cos(math.radians(262)), 32 + 27*math.sin(math.radians(262))
head = f'<path d="M{hx-9:.1f} {hy-1:.1f} L{hx+3:.1f} {hy-11:.1f} L{hx+3:.1f} {hy+9:.1f} Z" fill="{CREAM}"/>'
icons["morph"] = svg(ring + head + mark(tx=16.5, ty=17.5, s=0.5))

FILES = {"arch": "arch", "morph": "morph", "base": "kurenai-base", "lts": "kurenai-lts", "advanced": "kurenai-advanced", "uefi": "kurenai-uefi"}  # GRUB looks an icon up by the entry's --class
for name, s in icons.items():
    name = FILES[name]
    f = OUT / f"{name}.svg"; f.write_text(s)
    subprocess.run(["rsvg-convert", "-w", str(SIZE), "-h", str(SIZE), "-o", str(OUT / f"{name}.png"), str(f)], check=True)
    f.unlink()
print("icons:", ", ".join(sorted(icons)))
