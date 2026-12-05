#!/usr/bin/env python3
"""Render the Plymouth PNGs (spinner arcs, logo, password pill) with only the stdlib."""
import math, struct, sys, zlib, os

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
PRIMARY = (0xD0, 0xBC, 0xFF)
SURF_HIGH = (0x2B, 0x29, 0x30)
ON_SURF = (0xE6, 0xE0, 0xE9)

def png(path, w, h, px):
    raw = b"".join(b"\0" + bytes(c for p in px[y*w:(y+1)*w] for c in p) for y in range(h))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(os.path.join(OUT, path), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))

def aa(d):  # signed distance -> alpha (1px antialias)
    return max(0.0, min(1.0, 0.5 - d))

def arc(sweep_deg, size=64, r=26, thick=5):
    c = size / 2; px = []
    for y in range(size):
        for x in range(size):
            dx, dy = x + .5 - c, y + .5 - c
            ang = (math.degrees(math.atan2(dy, dx)) + 90) % 360
            dist = abs(math.hypot(dx, dy) - r) - thick / 2
            if ang > sweep_deg:  # round caps at the ends
                e = [(c + r*math.sin(math.radians(a)), c - r*math.cos(math.radians(a))) for a in (0, sweep_deg)]
                dist = min(math.hypot(x+.5-ex, y+.5-ey) for ex, ey in e) - thick / 2
            a = aa(dist)
            px.append((*PRIMARY, int(a * 255)))
    return size, size, px

def rounded_rect(w, h, rad, color, ring=None):
    px = []
    for y in range(h):
        for x in range(w):
            qx = max(abs(x + .5 - w/2) - (w/2 - rad), 0); qy = max(abs(y + .5 - h/2) - (h/2 - rad), 0)
            d = math.hypot(qx, qy) - rad
            px.append((*color, int(aa(d) * 255)))
    return w, h, px

def circle(size, color):
    return rounded_rect(size, size, size / 2, color)

def logo(size=96):
    # Material-ish mark: filled circle with a cut-out "M" made of two pills
    w = h = size; px = []
    c = size / 2
    for y in range(h):
        for x in range(w):
            d = math.hypot(x+.5-c, y+.5-c) - size*0.46
            a = aa(d)
            # carve three vertical strokes forming an abstract M
            for sx in (-0.2, 0, 0.2):
                cx = c + sx*size; top = c - size*0.18 + (0.08*size if sx == 0 else 0); bot = c + size*0.2
                qx = abs(x+.5-cx) - size*0.035; qy = max(top-(y+.5), (y+.5)-bot, 0)
                if max(qx, 0) == 0 and qy == 0: a *= 0.0
            px.append((*PRIMARY, int(a*255)))
    return w, h, px

os.makedirs(OUT, exist_ok=True)
for i in range(12):
    png(f"spinner-{i:02d}.png", *arc(20 + i * 23))          # 20°..273°
png("logo.png", *logo())
png("entry.png", *rounded_rect(640, 56, 28, SURF_HIGH))
png("dot.png", *circle(10, ON_SURF))
print("plymouth assets ->", OUT)
