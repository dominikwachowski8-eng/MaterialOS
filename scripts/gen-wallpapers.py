#!/usr/bin/env python3
"""Render MaterialOS's default wallpapers (soft colour blobs, 1920x1080 PNG) using only the standard library.
Usage: gen-wallpapers.py OUTDIR"""
import math, os, struct, sys, zlib

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
W, H = 1920, 1080
S = 4  # render at 1/4 size, then scale up smoothly: fast in pure Python, still looks soft

# name: background colour, then blobs as (x, y, radius, colour) in 0..1 units
WALLS = {
    "violet-dunes": ((28, 20, 44), [(.2, .3, .55, (124, 77, 255)), (.8, .75, .6, (208, 188, 255)), (.65, .15, .35, (255, 140, 180))]),
    "teal-tide":    ((10, 30, 34), [(.25, .7, .6, (0, 150, 136)), (.75, .3, .5, (128, 222, 234)), (.5, .95, .4, (38, 98, 166))]),
    "amber-glow":   ((40, 24, 10), [(.3, .35, .55, (255, 160, 0)), (.75, .7, .55, (255, 214, 140)), (.9, .1, .35, (230, 90, 60))]),
    "rose-mist":    ((38, 18, 26), [(.7, .35, .6, (240, 98, 146)), (.25, .75, .5, (255, 205, 210)), (.1, .1, .35, (149, 117, 205))]),
}


def png(path, w, h, rows):
    raw = b"".join(b"\0" + r for r in rows)
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def render(bg, blobs):
    w, h = W // S, H // S
    small = []
    for y in range(h):
        row = []
        for x in range(w):
            u, v = x / w, y / h * (H / W)
            r, g, b = bg
            for bx, by, rad, col in blobs:
                d = math.hypot(u - bx, v - by * (H / W)) / rad
                a = math.exp(-d * d * 2.2) * 0.9
                r, g, b = r + (col[0] - r) * a, g + (col[1] - g) * a, b + (col[2] - b) * a
            row.append((r, g, b))
        small.append(row)
    rows = []
    for Y in range(H):
        fy = min(Y / S, h - 1.001); y0 = int(fy); ty = fy - y0
        r0, r1 = small[y0], small[min(y0 + 1, h - 1)]
        out = bytearray()
        for X in range(W):
            fx = min(X / S, w - 1.001); x0 = int(fx); tx = fx - x0
            a, b2, c, d = r0[x0], r0[x0 + 1], r1[x0], r1[x0 + 1]
            n = ((X * 7 + Y * 13) % 5 - 2) * 0.6  # tiny dither so gradients don't band
            for k in range(3):
                top = a[k] + (b2[k] - a[k]) * tx
                bot = c[k] + (d[k] - c[k]) * tx
                out.append(max(0, min(255, int(top + (bot - top) * ty + n))))
        rows.append(bytes(out))
    return rows


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, (bg, blobs) in WALLS.items():
        png(os.path.join(OUT, name + ".png"), W, H, render(bg, blobs))
        print("wrote", name + ".png")
