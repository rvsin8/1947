#!/usr/bin/env python3
"""Draws the pictures in assets/textures/detail/ from nothing but numbers.

    python3 tools/make_detail_textures.py            all of them
    python3 tools/make_detail_textures.py jali print only these

Needs numpy, scipy and Pillow. The same script always draws the same pictures.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
from scipy.spatial import cKDTree

OUT = Path(__file__).resolve().parent.parent / "assets/textures/detail"


# ---------------------------------------------------------------- tools

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def clouds(size, waves, seed, octaves=5, fade=0.5):
    """Noise that repeats without a seam, 0..1."""
    rng = np.random.default_rng(seed)
    out = np.zeros((size, size))
    k = 1.0
    for o in range(octaves):
        n = waves * 2 ** o
        grid = rng.random((n, n))
        out += k * ndimage.zoom(np.pad(grid, 3, mode="wrap"), size / n, order=3, mode="grid-wrap", grid_mode=True)[
            int(3 * size / n):int(3 * size / n) + size, int(3 * size / n):int(3 * size / n) + size]
        k *= fade
    out -= out.min()
    return out / out.max()


def cells(size, count, seed, warp=0.0, waves=6):
    """How far each spot is from the border between the cells of `count` points, repeating without a
    seam."""
    rng = np.random.default_rng(seed)
    p = [rng.random(2)]
    apart = 0.62 / np.sqrt(count)
    while len(p) < count:
        q = rng.random(2)
        away = np.abs(np.array(p) - q)
        if np.hypot(*np.minimum(away, 1 - away).T).min() > apart * (1 - 0.5 * len(p) / count):
            p.append(q)
    p = np.array(p)
    all_p = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    y, x = np.mgrid[0:size, 0:size] / size
    if warp:
        x = x + (clouds(size, waves, seed + 1) - 0.5) * warp
        y = y + (clouds(size, waves, seed + 2) - 0.5) * warp
    spots = np.stack([y.ravel(), x.ravel()], 1)
    _, near = cKDTree(all_p).query(spots, k=4, workers=-1)
    first = all_p[near[:, 0]]
    away = np.full(len(spots), 9.0)
    for k in (1, 2, 3):
        other = all_p[near[:, k]]
        across = other - first
        long = np.hypot(across[:, 0], across[:, 1])
        away = np.minimum(away, (((first + other) / 2 - spots) * across).sum(1) / long)
    return away.reshape(size, size)


def slopes(height, strength):
    """Two channels of a normal map (+x right, +y up in the picture)."""
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    k = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
    return -gx * k * 0.5 + 0.5, gy * k * 0.5 + 0.5


def wrapped(size, draw_one, count, seed, scale=2):
    """Draws `count` things on a picture whose edges meet. draw_one(draw, rng, x, y) in big pixels."""
    rng = np.random.default_rng(seed)
    big = size * scale
    im = Image.new("L", (big * 3, big * 3), 0)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = rng.random(2) * big
        state = rng.bit_generator.state
        for i in (0, 1, 2):
            for j in (0, 1, 2):
                rng.bit_generator.state = state
                draw_one(d, rng, x + i * big, y + j * big)
    a = np.asarray(im, dtype=float) / 255.0
    a = a[big:2 * big, big:2 * big]
    return a.reshape(size, scale, size, scale).mean((1, 3))


def save(name, *channels, quality=92):
    a = np.stack(channels, -1)
    im = Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype("uint8"), {1: "L", 3: "RGB", 4: "RGBA"}[a.shape[-1]] if a.shape[-1] > 1 else None)
    im.save(OUT / (name + ".webp"), quality=quality, method=6, exact=True)
    print("%-22s %4d x %-4d %6.0f kB" % (name, im.width, im.height, (OUT / (name + ".webp")).stat().st_size / 1024))


# ---------------------------------------------------------------- the ground

def ground():
    """What lies on and in trodden earth, for 3 metres of lane. Red: cracks of dried mud. Green: grit
    and pebbles. Blue: straw. Alpha: prints of feet and sandals, 0.5 where nobody stepped."""
    n = 1024
    edge = cells(n, 210, 4, 0.05)
    gate = clouds(n, 3, 40, 4)
    big = 1.0 - smooth(0.0004, 0.0024, edge * (1.5 - 1.0 * clouds(n, 24, 41, 3)))
    fine = (1.0 - smooth(0.0003, 0.0013, cells(n, 1500, 5, 0.03, 12))) * 0.55
    cracks = np.maximum(big, fine * smooth(0.45, 0.75, gate))

    def stone(d, rng, x, y):
        r = rng.gamma(2.0, 1.7) + 1.4
        a = rng.random() * np.pi
        k = 0.6 + 0.4 * rng.random()
        pts = [(x + r * np.cos(t) * np.cos(a) - k * r * np.sin(t) * np.sin(a), y + r * np.cos(t) * np.sin(a) + k * r * np.sin(t) * np.cos(a)) for t in np.linspace(0, 2 * np.pi, 9)[:-1]]
        d.polygon(pts, fill=int(120 + 135 * rng.random()))
    pebbles = ndimage.gaussian_filter(wrapped(n, stone, 5200, 6), 0.7, mode="wrap")
    grit = clouds(n, 128, 7, 3, 0.7)

    def stalk(d, rng, x, y):
        length = rng.uniform(14, 74)
        a = rng.random() * 2 * np.pi
        bend = rng.normal(0, 0.22)
        pts = []
        for i in range(7):
            pts.append((x, y))
            x += np.cos(a) * length / 6
            y += np.sin(a) * length / 6
            a += bend / 6
        d.line(pts, fill=int(110 + 145 * rng.random()), width=int(rng.integers(2, 5)))
    straw = wrapped(n, stalk, 1500, 8)

    # Bare feet, and the soles of leather slippers, going up and down the lane.
    def foot(d, rng, x, y):
        a = rng.choice([0, np.pi]) + rng.normal(0, 0.35)
        size = rng.uniform(0.95, 1.2) * 4.0
        side = rng.choice([-1, 1])
        c, s = np.cos(a), np.sin(a)
        tone = int(120 + 120 * rng.random())

        def blob(u, v, ru, rv):
            d.polygon([(x + (u * side + ru * np.cos(t) * side) * c * size - (v + rv * np.sin(t)) * s * size,
                        y + (u * side + ru * np.cos(t) * side) * s * size + (v + rv * np.sin(t)) * c * size) for t in np.linspace(0, 2 * np.pi, 15)[:-1]], fill=tone)
        if rng.random() < 0.6:
            blob(0.0, 11.0, 4.6, 5.6)       # heel
            blob(-1.6, 1.0, 2.9, 9.0)       # outer edge
            blob(-0.2, -8.5, 6.2, 5.6)      # ball
            for i, (u, v, r) in enumerate([(4.8, -17.0, 2.5), (1.0, -18.2, 1.9), (-1.9, -17.4, 1.7), (-4.3, -15.8, 1.6), (-6.3, -13.6, 1.4)]):
                blob(u, v, r, r * 1.15)
        else:
            blob(0.0, 10.0, 5.6, 7.4)
            blob(-0.4, -6.5, 7.2, 11.5)
            blob(0.8, -18.0, 2.6, 5.0)      # turned-up toe
    prints = np.minimum(wrapped(n, foot, 34, 9), 1.0)
    print_height = 0.5 - 0.42 * ndimage.gaussian_filter(prints, 1.6, mode="wrap") + 0.22 * np.maximum(
        ndimage.gaussian_filter(prints, 5.0, mode="wrap") - ndimage.gaussian_filter(prints, 1.6, mode="wrap"), 0)
    save("ground_marks", cracks, 0.72 * pebbles + 0.28 * grit, straw, print_height)

    height = -1.5 * ndimage.gaussian_filter(cracks, 0.8, mode="wrap") + 1.6 * pebbles + 0.5 * grit + 0.9 * ndimage.gaussian_filter(straw, 0.6, mode="wrap") + 1.2 * clouds(n, 10, 11, 4)
    nx, ny = slopes(height, 1.1)
    fx, fy = slopes(print_height, 7.0)
    save("ground_marks_normal", nx, ny, fx, fy)


def swept():
    """The courtyard every morning: overlapping fans left by a short grass broom. Red and green: slope,
    blue: a little lighter and darker."""
    n = 1024
    rng = np.random.default_rng(21)
    y, x = np.mgrid[0:n, 0:n] / n
    height = np.zeros((n, n))
    top = np.full((n, n), -1.0)
    for k in range(90):
        cx, cy = rng.random(2)
        r = rng.uniform(0.16, 0.24)
        a0 = rng.normal(-np.pi / 2, 0.8)
        half = rng.uniform(0.6, 1.0)
        dx = (x - cx + 0.5) % 1.0 - 0.5
        dy = (y - cy + 0.5) % 1.0 - 0.5
        d = np.hypot(dx, dy)
        a = (np.arctan2(dy, dx) - a0 + np.pi) % (2 * np.pi) - np.pi
        band = smooth(r * 0.42, r * 0.55, d) * (1 - smooth(r * 0.92, r, d)) * (1 - smooth(half * 0.8, half, np.abs(a)))
        lines = np.interp(d * n, np.arange(0, 400), ndimage.gaussian_filter1d(rng.random(400), 0.9))
        k_now = band > 0.02
        height = np.where(k_now, height * (1 - band) + band * (lines - 0.5), height)
        top = np.where(k_now, k, top)
    height *= 0.35 + 0.65 * smooth(0.25, 0.6, clouds(n, 4, 22, 4))
    nx, ny = slopes(ndimage.gaussian_filter(height, 0.7, mode="wrap"), 1.9)
    save("swept", nx, ny, 0.5 + 0.5 * height)


# ---------------------------------------------------------------- plants

def tufts():
    """Eight small plants that grow where a wall meets the ground, on a grid of 4 x 2."""
    s = 3
    cell = 256 * s
    im = Image.new("RGBA", (cell * 4, cell * 2), (0, 0, 0, 0))
    rng = np.random.default_rng(31)

    def blade(d, x0, y0, lean, length, wide, tone, droop=0.6):
        left, right = [], []
        for i in range(13):
            u = i / 12
            x = x0 + lean * length * (u ** 1.5)
            y = y0 - length * (u - droop * abs(lean) * u ** 2.6)
            w = wide * (1 - u) ** 0.7 * (0.55 + 0.45 * min(1, u * 5))
            left.append((x - w, y))
            right.append((x + w, y))
        d.polygon(left + right[::-1], fill=tone)
        d.line([((l[0] + r[0]) / 2, l[1]) for l, r in zip(left, right)], fill=tuple(int(c * 0.80) for c in tone[:3]) + (255,), width=max(1, int(wide * 0.35)))

    def leaf(d, x, y, a, long, wide, tone):
        pts = []
        for t in np.linspace(0, 2 * np.pi, 18)[:-1]:
            u = (1 - np.cos(t)) / 2
            v = np.sin(t) * np.sin(np.pi * u ** 0.75) * wide
            pts.append((x + np.cos(a) * u * long - np.sin(a) * v, y + np.sin(a) * u * long + np.cos(a) * v))
        d.polygon(pts, fill=tone)
        d.line([(x, y), (x + np.cos(a) * long * 0.92, y + np.sin(a) * long * 0.92)], fill=tuple(int(c * 1.22) for c in tone[:3]) + (255,), width=2)

    greens = [(104, 112, 52), (122, 122, 60), (86, 98, 46), (140, 130, 70)]
    dry = [(176, 150, 92), (160, 132, 78), (190, 166, 108)]

    def tone(pick, spread=16):
        c = pick[rng.integers(len(pick))]
        k = rng.normal(0, spread)
        return tuple(int(np.clip(v + k, 0, 255)) for v in c) + (255,)

    for index in range(8):
        d = ImageDraw.Draw(im)
        ox, oy = (index % 4) * cell, (index // 4) * cell
        mid, foot = ox + cell / 2, oy + cell - 4
        inside = lambda v: float(np.clip(v, -0.85, 0.85))
        if index in (0, 1, 2):        # grass: fresh, mixed, burnt by the sun
            mix = [greens, greens + dry, dry][index]
            for _ in range([46, 52, 40][index]):
                blade(d, mid + rng.normal(0, 26 * s), foot, inside(rng.normal(0, 0.42)), rng.uniform(70, 215) * s * 0.92, rng.uniform(1.6, 3.4) * s, tone(mix))
        elif index == 3:              # tall seeding grass
            for _ in range(20):
                blade(d, mid + rng.normal(0, 16 * s), foot, inside(rng.normal(0, 0.4)), rng.uniform(60, 130) * s, rng.uniform(1.6, 3.0) * s, tone(greens + dry))
            for _ in range(9):
                lean, long = inside(rng.normal(0, 0.24)), rng.uniform(150, 225) * s
                blade(d, mid + rng.normal(0, 10 * s), foot, lean, long, 1.3 * s, tone(dry), 0.3)
                for i in range(16):
                    u = 0.76 + 0.24 * i / 16
                    x = mid + lean * long * u ** 1.5
                    y = foot - long * (u - 0.3 * abs(lean) * u ** 2.6)
                    leaf(d, x, y, -np.pi / 2 + rng.choice([-1, 1]) * 0.7, 9 * s, 2.2 * s, tone(dry))
        elif index in (4, 5):         # a broad-leaved weed, and one gone woody
            for _ in range(9 if index == 4 else 7):
                a = -np.pi / 2 + rng.normal(0, 0.62)
                x, y = mid + rng.normal(0, 8 * s), foot
                long = rng.uniform(90, 200) * s
                pts = [(x, y)]
                for i in range(12):
                    a += rng.normal(0, 0.05) + 0.03 * np.sign(a + np.pi / 2)
                    x += np.cos(a) * long / 12
                    y += np.sin(a) * long / 12
                    pts.append((x, min(y, foot)))
                d.line(pts, fill=tone(greens if index == 4 else dry), width=int(2.2 * s))
                for i in range(2, 13):
                    for side in (-1, 1):
                        size = (26 if index == 4 else 15) * s * (1.1 - i / 20)
                        leaf(d, *pts[i], a + side * rng.uniform(0.6, 1.2), size, size * 0.30, tone(greens, 20))
        elif index == 6:              # thorny dry scrub
            def twig(x, y, a, long, depth):
                x2, y2 = x + np.cos(a) * long, y + np.sin(a) * long
                d.line([(x, y), (x2, min(y2, foot))], fill=tone(dry, 10), width=max(1, int((depth + 0.6) * 0.8 * s)))
                if depth:
                    for _ in range(3):
                        twig(x2, y2, a + rng.normal(0, 0.55), long * rng.uniform(0.55, 0.85), depth - 1)
                elif rng.random() < 0.55:
                    leaf(d, x2, y2, rng.random() * 6.3, 10 * s, 3 * s, tone(greens))
            for _ in range(6):
                twig(mid + rng.normal(0, 6 * s), foot, -np.pi / 2 + rng.normal(0, 0.6), rng.uniform(34, 58) * s, 3)
        else:                         # a creeper, hanging down from the top edge
            for _ in range(11):
                x, y = mid + rng.normal(0, 46 * s), oy + 6
                a = np.pi / 2
                for i in range(int(rng.integers(12, 26))):
                    a = np.pi / 2 + (a - np.pi / 2) * 0.8 + rng.normal(0, 0.16)
                    x2, y2 = x + np.cos(a) * 9 * s, y + np.sin(a) * 9 * s
                    if y2 > oy + cell - 18 * s:
                        break
                    d.line([(x, y), (x2, y2)], fill=(96, 82, 52, 255), width=int(1.3 * s))
                    x, y = x2, y2
                    leaf(d, x, y, a + rng.choice([-1, 1]) * rng.uniform(0.3, 1.1), rng.uniform(15, 25) * s, 7.5 * s, tone(greens, 20))
        # Nothing may touch the neighbours.
        mask = Image.new("L", im.size, 255)
        ImageDraw.Draw(mask).rectangle([ox, oy, ox + cell - 1, oy + cell - 1], fill=0)
        keep = np.asarray(im).copy()
        cols = np.r_[ox:ox + 3 * s, ox + cell - 3 * s:ox + cell]
        keep[oy:oy + cell, cols, 3] = 0
        im = Image.fromarray(keep)
        outside = np.asarray(mask) > 0
        if index:
            keep = np.asarray(im).copy()
            done = np.zeros(outside.shape, bool)
            for k in range(index + 1):
                kx, ky = (k % 4) * cell, (k // 4) * cell
                done[ky:ky + cell, kx:kx + cell] = True
            keep[~done, 3] = 0
            im = Image.fromarray(keep)
    a = np.asarray(im, dtype=float) / 255.0
    a = np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1).reshape(512, s, 1024, s, 4).mean((1, 3))
    alpha = a[..., 3]
    # Colour runs on past the edges, so that far plants get no dark rims.
    colour = a[..., :3].copy()
    weight = alpha.copy()
    for r in (2, 6, 18):
        blur_c = np.stack([ndimage.gaussian_filter(a[..., i], r) for i in range(3)], -1)
        blur_w = ndimage.gaussian_filter(alpha, r)
        fill = weight < 0.02
        colour[fill] = blur_c[fill]
        weight[fill] = blur_w[fill]
    colour = np.where(weight[..., None] > 1e-4, colour / np.maximum(weight[..., None], 1e-4), 0.45)
    save("tufts", colour[..., 0], colour[..., 1], colour[..., 2], alpha)


# ---------------------------------------------------------------- wood and cloth

def jali():
    """A pierced wooden lattice of eight-pointed stars, two repeats across. Colour: how deep a point
    lies; alpha: wood or air."""
    n, k = 512, 4
    big = n * k
    im = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(im)
    step = big / 2
    bar = int(big * 0.020)
    for i in range(-1, 4):
        for j in range(-1, 4):
            cx, cy = i * step, j * step
            star = []
            for p in range(16):
                r = step * (0.40 if p % 2 == 0 else 0.285)
                star.append((cx + r * np.cos(p * np.pi / 8), cy + r * np.sin(p * np.pi / 8)))
            d.line(star + star[:2], fill=255, width=bar, joint="curve")
            small = [(cx + step * 0.13 * np.cos(p * np.pi / 4 + np.pi / 8), cy + step * 0.13 * np.sin(p * np.pi / 4 + np.pi / 8)) for p in range(8)]
            d.polygon(small, fill=255)
            for p in range(8):
                a = p * np.pi / 4
                b = a + np.pi / 8
                d.line([(cx + step * 0.12 * np.cos(b), cy + step * 0.12 * np.sin(b)), (cx + step * 0.285 * np.cos(b), cy + step * 0.285 * np.sin(b))], fill=255, width=int(bar * 0.8))
                d.line([(cx + step * 0.40 * np.cos(a), cy + step * 0.40 * np.sin(a)), (cx + step * 0.62 * np.cos(a), cy + step * 0.62 * np.sin(a))], fill=255, width=bar)
            hx, hy = cx + step / 2, cy + step / 2
            r = step * 0.19
            box = [(hx - r, hy), (hx, hy - r), (hx + r, hy), (hx, hy + r)]
            d.line(box + box[:2], fill=255, width=bar, joint="curve")
    a = np.asarray(im, dtype=float).reshape(n, k, n, k).mean((1, 3)) / 255.0
    inside = ndimage.distance_transform_edt(np.tile(a > 0.5, (3, 3)))[n:2 * n, n:2 * n]
    round_ = np.clip(inside / 7.0, 0, 1)
    grain = clouds(n, 6, 51, 5)
    shade = (0.55 + 0.45 * round_) * (0.86 + 0.28 * grain)
    save("jali", shade, shade, shade, a)


def prints():
    """Block prints for any dye. Red: a running border, repeating along x, its hem at the bottom.
    Green: small sprigs. Blue: creases of cloth that lay folded."""
    n, k = 512, 3
    big = n * k

    def motif(d, cx, cy, r, a0=0.0, petals=8):
        for p in range(petals):
            a = a0 + p * 2 * np.pi / petals
            x, y = cx + np.cos(a) * r * 0.62, cy + np.sin(a) * r * 0.62
            pts = [(x + np.cos(a) * r * 0.38 * np.cos(t) - np.sin(a) * r * 0.17 * np.sin(t), y + np.sin(a) * r * 0.38 * np.cos(t) + np.cos(a) * r * 0.17 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 14)]
            d.polygon(pts, fill=255)
        d.ellipse([cx - r * 0.16, cy - r * 0.16, cx + r * 0.16, cy + r * 0.16], fill=255)

    border = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(border)
    for y0, y1 in [(0.05, 0.075), (0.10, 0.11), (0.86, 0.87), (0.895, 0.935)]:
        d.rectangle([0, int(y0 * big), big, int(y1 * big)], fill=255)
    for i in range(-1, 5):
        cx = (i + 0.5) * big / 4
        motif(d, cx, big * 0.60, big * 0.105)
        # A cone-shaped leaf between two flowers.
        x = cx + big / 8
        pts = [(x + big * 0.050 * np.sin(np.pi * u ** 1.6) * s + big * 0.03 * (1 - u) ** 3, big * (0.75 - 0.42 * u) if s > 0 else big * (0.75 - 0.42 * u)) for s, us in ((1, np.linspace(0, 1, 16)), (-1, np.linspace(1, 0, 16))) for u in us]
        d.polygon([(a, b) for a, b in pts], fill=255)
    for i in range(33):
        x = i * big / 32
        d.polygon([(x - big / 80, big * 0.80), (x, big * 0.765), (x + big / 80, big * 0.80), (x, big * 0.835)], fill=255)
        d.polygon([(x, big * 0.14), (x + big / 64, big * 0.20), (x + big / 32, big * 0.14)], fill=255)

    sprig = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(sprig)
    for i in range(5):
        for j in range(5):
            cx, cy = (i + (j % 2) * 0.5) * big / 4, j * big / 4
            motif(d, cx, cy, big * 0.045, np.pi / 10, 5)
            d.line([(cx, cy + big * 0.035), (cx + big * 0.012, cy + big * 0.085)], fill=255, width=int(big * 0.006))
            for s in (-1, 1):
                d.ellipse([cx + s * big * 0.022 - big * 0.014, cy + big * 0.056 - big * 0.007, cx + s * big * 0.022 + big * 0.014, cy + big * 0.056 + big * 0.007], fill=255)
    down = lambda im: np.asarray(im, dtype=float).reshape(n, k, n, k).mean((1, 3)) / 255.0
    # A hand-pressed block never takes evenly.
    uneven = 0.62 + 0.55 * clouds(n, 24, 61, 4)
    y, x = np.mgrid[0:n, 0:n] / n
    crease = np.zeros((n, n))
    wob = (clouds(n, 5, 62, 4) - 0.5) * 0.02
    for c in (0.0, 0.25, 0.5, 0.75):
        crease += np.exp(-(((x + wob - c + 0.5) % 1.0 - 0.5) / 0.0045) ** 2) * (1 if c in (0.0, 0.5) else -0.8)
        crease += np.exp(-(((y + wob - c + 0.5) % 1.0 - 0.5) / 0.0045) ** 2) * (0.8 if c in (0.25, 0.75) else -0.7)
    save("prints", down(border) * uneven, down(sprig) * uneven, 0.5 + 0.28 * crease + 0.25 * (clouds(n, 14, 63, 5) - 0.5))


# ---------------------------------------------------------------- marks on walls and on the ground

def marks():
    n = 256
    y, x = np.mgrid[0:n, 0:n] / n
    puff = clouds(n, 4, 71, 5)
    # Soot over a lamp niche: narrow below, wide and thin above.
    u = 1.0 - y
    wide = 0.10 + 0.24 * u ** 0.8
    a = np.exp(-((x - 0.5 + (puff - 0.5) * 0.10) / wide) ** 2) * smooth(0.02, 0.10, u) * (1 - smooth(0.35, 0.98, u + (puff - 0.5) * 0.4))
    save("soot", *[np.full((n, n), v) for v in (0.055, 0.045, 0.038)], np.clip(a * (0.75 + 0.5 * puff), 0, 1) * 0.92)
    # Rain and slops running down from a spout.
    h = 512
    yy, xx = np.mgrid[0:h, 0:n]
    xx, yy = xx / n, yy / h
    rng = np.random.default_rng(72)
    a = np.zeros((h, n))
    for _ in range(34):
        c = rng.normal(0.5, 0.13)
        w = rng.uniform(0.008, 0.045)
        end = rng.uniform(0.35, 1.0)
        path = c + 0.012 * np.sin(yy * rng.uniform(8, 20) + rng.random() * 6)
        a = np.maximum(a, np.exp(-((xx - path) / w) ** 2) * (1 - smooth(end * 0.7, end, yy)) * rng.uniform(0.3, 0.9))
    a *= smooth(0.0, 0.03, yy) * smooth(0, 0.12, xx) * smooth(0, 0.12, 1 - xx)
    tall = np.vstack([clouds(n, 6, 73, 4), clouds(n, 6, 74, 4)])
    save("streaks", 0.20 + 0.05 * tall, 0.155 + 0.04 * tall, 0.10 + 0.03 * tall, np.clip(a * (0.6 + 0.7 * tall), 0, 1) * 0.8)
    # Water spilt on earth.
    r = np.hypot(x - 0.5, y - 0.5) * 2 + (puff - 0.5) * 0.75
    save("spill", *[np.full((n, n), v) for v in (0.165, 0.115, 0.075)], (1 - smooth(0.52, 0.72, r)) * (0.70 + 0.25 * puff) * (1 - smooth(0.85, 1.0, np.hypot(x - 0.5, y - 0.5) * 2)))
    # A patch of fresh mud plaster, put on by hand in arcs.
    r = np.maximum(np.abs(x - 0.5), np.abs(y - 0.5)) * 2 + (clouds(n, 3, 75, 5) - 0.5) * 0.55
    arcs = 0.5 + 0.5 * np.sin(np.hypot(x - 0.1, y - 1.3) * 150 + puff * 5)
    tone = 0.88 + 0.16 * arcs * clouds(n, 5, 76, 3)
    save("patch", 0.60 * tone, 0.455 * tone, 0.30 * tone, (1 - smooth(0.60, 0.68, r)) * 0.78)
    # Cinders and ash by a hearth.
    r = np.hypot(x - 0.5, y - 0.5) * 2 + (puff - 0.5) * 0.6
    ash = smooth(0.35, 0.65, clouds(n, 9, 77, 5))
    save("ash", 0.12 + 0.42 * ash, 0.11 + 0.39 * ash, 0.10 + 0.35 * ash, (1 - smooth(0.35, 0.80, r)) * (0.55 + 0.4 * puff) * (1 - smooth(0.85, 1.0, np.hypot(x - 0.5, y - 0.5) * 2)))


def chalk():
    """What children draw: squares for hopping on the ground, and a house on a wall."""
    s = 4

    def rough(im, w, h, seed, strength=0.95):
        a = np.asarray(im, dtype=float).reshape(h, s, w, s).mean((1, 3)) / 255.0
        g = clouds(max(w, h), 60, seed, 3, 0.8)[:h, :w]
        g2 = clouds(max(w, h), 5, seed + 1, 4)[:h, :w]
        a = a * smooth(0.22, 0.58, g + 0.35 * a) * (0.45 + 0.7 * g2)
        return np.clip(a, 0, 1) * strength

    def line(d, rng, pts, width):
        out = []
        for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
            k = max(2, int(np.hypot(x1 - x0, y1 - y0) / (12 * s)))
            for i in range(k):
                out.append((x0 + (x1 - x0) * i / k + rng.normal(0, 0.8 * s), y0 + (y1 - y0) * i / k + rng.normal(0, 0.8 * s)))
        out.append(pts[-1])
        d.line(out, fill=255, width=int(width * s), joint="curve")

    w, h = 256, 640
    rng = np.random.default_rng(81)
    im = Image.new("L", (w * s, h * s), 0)
    d = ImageDraw.Draw(im)
    unit = 100 * s
    left, y = 28 * s, (h - 30) * s
    rows = [1, 1, 2, 1, 2]
    for boxes in rows:
        if boxes == 1:
            x0 = left + unit * 0.5
            line(d, rng, [(x0, y), (x0 + unit, y), (x0 + unit, y - unit), (x0, y - unit), (x0, y)], 3.2)
        else:
            line(d, rng, [(left, y), (left + 2 * unit, y), (left + 2 * unit, y - unit), (left, y - unit), (left, y)], 3.2)
            line(d, rng, [(left + unit, y), (left + unit, y - unit)], 3.2)
        y -= unit
    d.arc([left + unit * 0.35, y - unit * 0.62, left + unit * 1.65, y + unit * 0.62], 180, 360, fill=255, width=int(3.2 * s))
    a = rough(im, w, h, 82)
    save("chalk_squares", *[np.full((h, w), v) for v in (0.93, 0.90, 0.84)], a)

    w, h = 512, 384
    rng = np.random.default_rng(83)
    im = Image.new("L", (w * s, h * s), 0)
    d = ImageDraw.Draw(im)
    p = lambda *q: [(a * s, b * s) for a, b in q]
    line(d, rng, p((150, 300), (150, 190), (330, 190), (330, 300), (150, 300)), 4)       # a house
    line(d, rng, p((140, 190), (140, 172), (340, 172), (340, 190)), 4)
    line(d, rng, p((215, 300), (215, 232), (258, 232), (258, 300)), 3.4)
    line(d, rng, p((172, 212), (200, 212), (200, 238), (172, 238), (172, 212)), 3)
    line(d, rng, p((282, 212), (310, 212), (310, 238), (282, 238), (282, 212)), 3)
    for i in range(9):                                                                     # the sun
        t = i * 2 * np.pi / 9
        line(d, rng, p((420 + 34 * np.cos(t), 80 + 34 * np.sin(t)), (420 + 54 * np.cos(t), 80 + 54 * np.sin(t))), 3)
    line(d, rng, p(*[(420 + 24 * np.cos(t), 80 + 24 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 16)]), 3.4)
    for x, k in ((40, 1.0), (76, 0.92), (106, 0.62), (128, 0.5)):                          # a family of four
        top = 300 - 92 * k
        line(d, rng, p(*[(x + 11 * k * np.cos(t), top + 11 * k * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 12)]), 3)
        line(d, rng, p((x, top + 11 * k), (x, top + 56 * k)), 3)
        line(d, rng, p((x - 17 * k, top + 34 * k), (x + 17 * k, top + 30 * k)), 3)
        line(d, rng, p((x - 12 * k, 300), (x, top + 56 * k), (x + 12 * k, 300)), 3)
    line(d, rng, p((372, 262), (438, 258), (438, 296)), 4)                                  # a goat, more or less
    line(d, rng, p((372, 262), (372, 298)), 4)
    line(d, rng, p((388, 262), (388, 296)), 3)
    line(d, rng, p((424, 260), (424, 296)), 3)
    line(d, rng, p((438, 258), (456, 236), (474, 244), (458, 254)), 4)
    line(d, rng, p((456, 236), (446, 220)), 3)
    line(d, rng, p((372, 262), (360, 250)), 3)
    a = rough(im, w, h, 84, 0.8)
    save("chalk_house", *[np.full((h, w), v) for v in (0.92, 0.88, 0.82)], a)


ALL = {"ground": ground, "swept": swept, "tufts": tufts, "jali": jali, "prints": prints, "marks": marks, "chalk": chalk}

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or ALL:
        ALL[name]()
