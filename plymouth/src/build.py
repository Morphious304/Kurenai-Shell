#!/usr/bin/env python3
"""Rebuilds the small images of the KURENAI Plymouth theme in the built-in colours.
Same as:  python3 boxgen.py --defaults --out DIR   (standard library only; no Pillow or fonts needed any more).
Usage: build.py [--out DIR]   (the ring frames are NOT built here: kurenai-plymouth copies them from your installed tech_a)"""
import argparse, pathlib, subprocess, sys
here = pathlib.Path(__file__).resolve().parent
ap = argparse.ArgumentParser(); ap.add_argument("--out", default=str(here.parent / "kurenai_tech")); a = ap.parse_args()
subprocess.run([sys.executable, "-I", str(here / "boxgen.py"), "--defaults", "--out", a.out], check=True)
# placeholder logo: kurenai-plymouth install swaps in your own
import struct, zlib
def png(path, w, h):
    raw = b"".join(b"\x00" + b"\x00\x00\x00\x00" * w for _ in range(h))
    ch = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    pathlib.Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b""))
png(pathlib.Path(a.out) / "logo.png", 2, 2)
print("built", a.out)
