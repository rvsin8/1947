"""Original patterns and lettering for the props, computed from scratch. Colours are sRGB.

    python3 tools/props/patterns.py        writes tools/props/patterns/*.webp

The four cloth patterns repeat and may be used by anybody working on the game. No motif is copied
from a photograph or a museum piece: the notes in manifest.json say what kind of thing each one is."""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "patterns")
FONTS = os.path.join(HERE, "..", "..", "assets", "fonts")

UNDYED = (0xBF, 0xB3, 0x9B)
INDIGO = (0x29, 0x38, 0x6A)
MADDER = (0x8A, 0x35, 0x29)
TURMERIC = (0xCE, 0x9D, 0x30)
WASHED_BLUE = (0x5B, 0x72, 0x86)


def yarn(shape, seed, along=1, k=0.10):
    """Uneven thread: every row (or column) a little lighter or darker, and thicker and thinner along it."""
    r = np.random.default_rng(seed)
    h, w = shape
    n = h if along == 1 else w
    line = r.normal(0, 1, n)
    slub = np.asarray(Image.fromarray(((r.random((h // 8, w // 8)) * 255)).astype(np.uint8)).resize((w, h), Image.BICUBIC), dtype=float) / 255 - 0.5
    body = np.repeat(line[:, None], w, 1) if along == 1 else np.repeat(line[None, :], h, 0)
    return 1.0 + k * (0.55 * body.clip(-2, 2) * 0.6 + slub * 1.3 + r.normal(0, 0.35, shape))


def tone(img, k):
    return np.clip(img * k[..., None], 0, 255)


def dhurrie(size=512):
    """Weft stripes of a flat-woven cotton rug: broad indigo and undyed, a madder pin line, and a band of
    small stepped triangles. Repeats both ways."""
    y = np.arange(size)[:, None] / size; x = np.arange(size)[None, :] / size
    y = np.repeat(y, size, 1); x = np.repeat(x, size, 0)
    img = np.zeros((size, size, 3)); img[:] = UNDYED
    def band(a, b, c):
        img[(y >= a) & (y < b)] = c
    band(0.00, 0.17, INDIGO); band(0.20, 0.215, MADDER); band(0.235, 0.25, INDIGO)
    band(0.43, 0.445, INDIGO); band(0.465, 0.48, MADDER); band(0.50, 0.67, WASHED_BLUE); band(0.70, 0.715, MADDER); band(0.735, 0.75, INDIGO)
    band(0.93, 0.945, INDIGO); band(0.965, 0.98, MADDER)
    # Stepped triangles, nine steps high as a weaver would count them.
    for low, colour in ((0.27, MADDER), (0.77, INDIGO)):
        v = (y - low) / 0.14
        steps = np.floor(np.clip(v, 0, 0.999) * 9) / 9
        u = np.abs(((x * 8) % 1.0) - 0.5) * 2
        img[(v >= 0) & (v < 1) & (np.floor(u * 9) / 9 < 1 - steps - 0.1)] = colour
    ribs = 0.90 + 0.10 * np.sin(np.arange(size) / size * 2 * np.pi * 128)[:, None] ** 2
    return tone(tone(img, np.repeat(ribs, size, 1)), yarn((size, size), 3, 1, 0.13))


def sprig(size=512):
    """A hand-stamped cotton: an undyed five-petalled flower on a bent stem, on washed indigo, set half a step over in every
    second row. No two stamps carry quite the same dye."""
    s = size
    img = np.zeros((s, s, 3)); img[:] = np.array(INDIGO) * 0.46 + np.array(WASHED_BLUE) * 0.42 + np.array(UNDYED) * 0.04
    r = np.random.default_rng(11)
    k = 4
    big = Image.new("L", (s * k // 2, s * k // 2), 0)
    n = 4  # stamps across
    step = s * k // 2 / n
    for row in range(n):
        for col in range(-1, n + 1):
            cx = (col + 0.5 + 0.5 * (row % 2)) * step; cy = (row + 0.5) * step
            stamp = Image.new("L", (int(step), int(step)), 0); d = ImageDraw.Draw(stamp); c = step / 2
            head = (c + 0.05 * step, c - 0.13 * step)
            for i in range(5):  # petals round an open eye
                q = np.radians(i * 72 - 90 + 8); px = head[0] + np.cos(q) * 0.115 * step; py = head[1] + np.sin(q) * 0.115 * step
                d.polygon([(px + np.cos(t) * 0.085 * step * np.cos(q) - np.sin(t) * 0.052 * step * np.sin(q),
                            py + np.cos(t) * 0.085 * step * np.sin(q) + np.sin(t) * 0.052 * step * np.cos(q)) for t in np.linspace(0, 2 * np.pi, 24)], fill=255)
            e = 0.030 * step; d.ellipse([head[0] - e, head[1] - e, head[0] + e, head[1] + e], fill=255)
            stem = [(head[0] - 0.09 * step * np.sin(t * 1.9), head[1] + (0.17 + 0.34 * t) * step) for t in np.linspace(0, 1, 20)]
            d.line(stem, fill=255, width=max(int(step * 0.024), 1), joint="curve")
            for t, way in ((6, 1), (12, -1)):  # two narrow leaves
                x0, y0 = stem[t]; tip = (x0 + way * 0.21 * step, y0 - 0.10 * step); nx, ny = 0.10 * step * 0.35, way * 0.21 * step * 0.20
                d.polygon([(x0, y0), ((x0 + tip[0]) / 2 - nx, (y0 + tip[1]) / 2 - abs(ny)), tip, ((x0 + tip[0]) / 2 + nx, (y0 + tip[1]) / 2 + abs(ny))], fill=255)
            keep = int(255 * (0.80 + 0.20 * r.random()))
            big.paste(keep, (int(cx - step / 2), int(cy - step / 2)), stamp)
    mask = np.asarray(big.resize((s, s), Image.LANCZOS), dtype=float) / 255
    worn = np.asarray(Image.fromarray((r.random((s // 3, s // 3)) * 255).astype(np.uint8)).resize((s, s), Image.BICUBIC), dtype=float) / 255
    mask = np.clip(mask * (0.55 + 0.75 * worn), 0, 1)[..., None]
    img = img * (1 - mask) + np.array(UNDYED) * 0.96 * mask
    return tone(tone(img, yarn((s, s), 5, 1, 0.06)), yarn((s, s), 6, 0, 0.06))


def check(size=512):
    """Coarse hand-loomed check for straps and linings: undyed with indigo and a single madder thread."""
    s = size; img = np.zeros((s, s, 3)); img[:] = UNDYED
    a = np.arange(s) / s * 4 % 1
    across = np.repeat(a[None, :], s, 0); down = np.repeat(a[:, None], s, 1)
    for g in (across, down):
        k = ((g > 0.10) & (g < 0.34))[..., None] * 0.5
        img = img * (1 - k) + np.array(INDIGO) * k
        k = ((g > 0.62) & (g < 0.655))[..., None] * 0.6
        img = img * (1 - k) + np.array(MADDER) * k
    return tone(tone(img, yarn((s, s), 7, 1, 0.09)), yarn((s, s), 8, 0, 0.09))


def embroidery(size=1024):
    """The face of the fan: floss laid in lozenges on madder cotton, each half with its own direction of
    stitch, so that it catches the light in two tones. Drawn for this game; it is no known family's design."""
    s = size
    y, x = np.mgrid[0:s, 0:s] / s * 2 - 1
    img = np.zeros((s, s, 3)); img[:] = np.array(MADDER) * 0.86
    ground = tone(tone(img, yarn((s, s), 21, 1, 0.09)), yarn((s, s), 22, 0, 0.09))
    out = ground.copy()
    n = 6.0
    u = (x + y) * n * 0.5; v = (x - y) * n * 0.5
    iu, iv = np.floor(u), np.floor(v)
    fu, fv = np.abs(u - iu - 0.5) * 2, np.abs(v - iv - 0.5) * 2
    inside = np.maximum(np.abs(x), np.abs(y)) < 0.80
    ring = (np.abs(iu + 0.5 + iv + 0.5) + np.abs(iu - iv)).astype(int)
    half = (x * n * 0.5 * 2) % 1.0 < 0.5
    stitch = np.where(half, np.sin(y * s * 0.62), np.sin(x * s * 0.62)) * 0.5 + 0.5
    floss = np.where(((iu + iv).astype(int) % 2 == 0)[..., None], np.array(TURMERIC), np.array(UNDYED) * 0.98)
    lit = np.where(half, 1.04, 0.80) * (0.74 + 0.30 * stitch)
    cell = inside & (np.maximum(fu, fv) < 0.78) & ~((np.maximum(fu, fv) > 0.34) & (np.maximum(fu, fv) < 0.44))
    out[cell] = tone(floss, lit)[cell]
    m = np.maximum(np.abs(x), np.abs(y))
    rim = (m > 0.86) & (m < 0.93)
    dash = (np.where(np.abs(x) > np.abs(y), y, x) * 26) % 1.0 < 0.62
    out[rim & dash] = tone(np.broadcast_to(np.array(TURMERIC), (s, s, 3)) * 0.9, 0.78 + 0.3 * stitch)[rim & dash]
    # A few stitches have worn through.
    r = np.random.default_rng(31)
    lost = np.asarray(Image.fromarray((r.random((s // 7, s // 26)) * 255).astype(np.uint8)).resize((s, s), Image.BICUBIC), dtype=float) / 255 > 0.93
    out[lost & cell] = ground[lost & cell] * 0.92
    return out


def lettering(lines, size, font="ArchivoNarrow.ttf", weight=700, bridges=True, blur=0.0, seed=4):
    """White on black, for a stencil or a sign-writer's brush. lines: [words, height, x, y] in shares of
    the picture; `bridges` leaves the gaps that hold a stencil together."""
    w, h = size
    k = 3
    img = Image.new("L", (w * k, h * k), 0); d = ImageDraw.Draw(img)
    for words, tall, cx, cy in lines:
        f = ImageFont.truetype(os.path.join(FONTS, font), int(h * k * tall))
        try:
            f.set_variation_by_axes([weight])
        except (OSError, ValueError):
            pass
        width = sum(f.getlength(ch) for ch in words) + (len(words) - 1) * h * k * tall * 0.05
        x = cx * w * k - width / 2
        for ch in words:
            box = f.getbbox(ch, anchor="ls")
            base = cy * h * k + h * k * tall * 0.36
            d.text((x, base), ch, font=f, fill=255, anchor="ls")
            if bridges and ch in "ABDOPQR0469":
                mid = x + (box[0] + box[2]) / 2; e = h * k * tall * 0.028
                d.rectangle([mid - e, base - h * k * tall * 1.0, mid + e, base + h * k * tall * 0.1], fill=0)
            x += f.getlength(ch) + h * k * tall * 0.05
    img = img.resize((w, h), Image.LANCZOS)
    if blur:
        img = img.filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(img, dtype=float)
    r = np.random.default_rng(seed)
    thin = np.asarray(Image.fromarray((r.random((h // 5 + 1, w // 5 + 1)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), dtype=float) / 255
    a *= np.clip(0.55 + thin * 0.75, 0, 1)
    return np.repeat(a[..., None], 3, 2)


def washed_board(w=768, h=1024):
    """What is left on a writing board after it has been washed: ruled lines and the drag of a wet palm.
    Deliberately no letters, in any script. Dark on black, laid on as a stain."""
    r = np.random.default_rng(17)
    img = Image.new("L", (w, h), 0); d = ImageDraw.Draw(img)
    for i in range(7):
        y = h * (0.15 + i * 0.115)
        pts = [(w * (0.08 + 0.84 * t), y + 3 * np.sin(t * 3 + i) + r.normal(0, 0.5)) for t in np.linspace(0, 1, 40)]
        d.line(pts, fill=int(120 + 50 * r.random()), width=3)
    img = img.filter(ImageFilter.GaussianBlur(1.1))
    a = np.asarray(img, dtype=float)
    smear = np.asarray(Image.fromarray((r.random((26, 9)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), dtype=float) / 255
    a *= np.clip(smear * 1.5 - 0.15, 0, 1)
    drag = np.asarray(Image.fromarray((r.random((90, 5)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), dtype=float) / 255
    a += np.clip(drag - 0.55, 0, 1) * 120 * smear
    return np.repeat(np.clip(a, 0, 255)[..., None], 3, 2)


def make():
    os.makedirs(OUT, exist_ok=True)
    pictures = {
        "dhurrie": dhurrie(), "sprig": sprig(), "check": check(), "embroidery": embroidery(),
        "fire": lettering([["FIRE", 0.62, 0.5, 0.5]], (512, 256), weight=700, bridges=False, blur=0.6, seed=4),
        "lamp_room": lettering([["LAMP ROOM", 0.62, 0.5, 0.5]], (1024, 170), weight=600, bridges=False, blur=0.5, seed=5),
        "crate_end": lettering([["LAHORE TO", 0.135, 0.5, 0.125], ["AMRITSAR", 0.21, 0.5, 0.375], ["9.20  MON", 0.15, 0.5, 0.625], ["11 AUG", 0.15, 0.5, 0.875]], (768, 597), weight=700, seed=6),
        "washed_board": washed_board(),
    }
    for name, a in pictures.items():
        Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT, name + ".webp"), quality=88, method=6)
        print(name, a.shape[1], "x", a.shape[0], os.path.getsize(os.path.join(OUT, name + ".webp")))


if __name__ == "__main__":
    sys.exit(make())
