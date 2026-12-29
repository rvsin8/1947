"""Weaves and prints, drawn in code. Each picture repeats; its size in metres stands in REPEAT."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

REPEAT = {"khaddar": 0.052, "mulmul": 0.036, "sprig": 0.092, "check": 0.150, "dots": 0.090, "stripe": 0.090, "bud": 0.074, "vine": 0.118, "rib": 0.060}


def _threads(n, count, rng, uneven):
    """Tone and height of `count` yarns over n pixels, some thicker than others."""
    edges = np.cumsum(rng.normal(1, uneven, count).clip(0.5, 1.6))
    edges = np.concatenate([[0], edges]) / edges[-1] * n
    x = np.arange(n) + 0.5
    i = np.searchsorted(edges, x) - 1
    u = (x - edges[i]) / (edges[i + 1] - edges[i])
    return i, np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1))


def weave(n, count, seed, uneven, slub):
    rng = np.random.default_rng(seed)
    iw, hw = _threads(n, count, rng, uneven)
    jf, hf = _threads(n, count, rng, uneven)
    over = ((iw[None, :] + jf[:, None]) % 2) == 0
    warp, weft = hw[None, :] * np.ones((n, 1)), hf[:, None] * np.ones((1, n))
    height = np.where(over, warp * (0.6 + 0.4 * weft), weft * (0.6 + 0.4 * warp))
    tone_w, tone_f = rng.normal(0, 1, count)[iw][None, :], rng.normal(0, 1, count)[jf][:, None]
    # Handspun yarn swells here and there.
    swell = ndimage.gaussian_filter(rng.normal(0, 1, (n, n)), (0.7, 16), mode="wrap") * 16 * slub
    swell2 = ndimage.gaussian_filter(rng.normal(0, 1, (n, n)), (16, 0.7), mode="wrap") * 16 * slub
    tone = 0.90 + 0.011 * np.where(over, tone_w, tone_f) + 0.012 * np.where(over, swell2, swell) - 0.13 * (1 - height)
    return tone, height + 0.18 * np.where(over, swell2, swell)


def normal(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    m = np.stack([-dx, dy, np.ones_like(dx)], 2)
    m /= np.linalg.norm(m, axis=2, keepdims=True)
    return m * 0.5 + 0.5


def save(a, path):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path)


def buti(n, seed):
    """A block print: a bent stem, two leaves and a bud, set in half-drop. The block is worn and the dye uneven."""
    big = np.zeros((n, n))
    yy, xx = np.mgrid[0:n, 0:n] / n
    rng = np.random.default_rng(seed)

    def ellipse(cx, cy, a, b, t):
        out = 0
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                x, y = xx - cx - ox, yy - cy - oy
                u, v = x * np.cos(t) + y * np.sin(t), -x * np.sin(t) + y * np.cos(t)
                out = np.maximum(out, np.clip((1 - np.sqrt((u / a) ** 2 + (v / b) ** 2)) * min(a, b) * n / 1.6, 0, 1))
        return out

    for cx, cy, s in ((0.25, 0.25, 1), (0.75, 0.75, -1)):
        for i in range(12):
            t = i / 11
            big = np.maximum(big, ellipse(cx + s * 0.035 * np.sin(t * 2.4), cy + 0.105 - 0.17 * t, 0.0085, 0.012, 0))
        big = np.maximum(big, ellipse(cx + s * 0.052, cy + 0.020, 0.044, 0.017, -s * 0.7))
        big = np.maximum(big, ellipse(cx - s * 0.030, cy + 0.052, 0.040, 0.015, s * 0.75))
        for a in (-0.55, 0, 0.55):
            big = np.maximum(big, ellipse(cx + s * 0.026 + 0.026 * np.sin(a), cy - 0.092 - 0.014 * np.cos(a), 0.0125, 0.027, a))
        big = np.maximum(big, ellipse(cx + s * 0.26, cy - 0.01, 0.011, 0.011, 0))
        big = np.maximum(big, ellipse(cx + s * 0.02, cy + 0.255, 0.009, 0.009, 0))
    wear = ndimage.gaussian_filter(rng.normal(0, 1, (n, n)), 3, mode="wrap") * 9
    return big * np.clip(0.86 + 0.20 * wear, 0.25, 1)


def pictures(folder):
    folder = Path(folder)
    n = 512
    t, h = weave(n, 56, 4, 0.14, 0.6)
    save(np.repeat(t[..., None], 3, 2), folder / "khaddar.png")
    save(normal(h, 1.5), folder / "khaddar_normal.png")
    t2, h2 = weave(n, 56, 9, 0.10, 0.4)
    save(np.repeat(t2[..., None], 3, 2), folder / "mulmul.png")
    # Red-brown ground with a pale print, for Mother; the yarn shows through both.
    fine, _ = weave(n, 60, 11, 0.12, 0.6)
    p = buti(n, 5)[..., None]
    ground, ink = np.array([0.430, 0.135, 0.115]), np.array([0.800, 0.610, 0.390])
    save((ground * (1 - p * 0.86) + ink * p * 0.86) * (fine[..., None] / 0.9), folder / "sprig.png")
    # Indigo check for Father's tehmat, woven, so that crossings are darker.
    yy, xx = np.mgrid[0:n, 0:n] / n
    band = lambda x, a, b: ((x > a) & (x < b)).astype(float)
    line = lambda x: 0.92 * band(x, 0.05, 0.095) + 0.92 * band(x, 0.125, 0.140) + 0.55 * band(x, 0.50, 0.70) + 0.92 * band(x, 0.590, 0.610)
    blue, pale, dark = np.array([0.165, 0.200, 0.330]), np.array([0.690, 0.680, 0.650]), np.array([0.095, 0.115, 0.215])
    fine2, _ = weave(n, 75, 21, 0.10, 0.5)
    wx, wy = line(xx)[..., None], line(yy)[..., None]
    c = np.where(wx > 0.8, pale, np.where(wx > 0.4, dark, blue)) * 0.5 + np.where(wy > 0.8, pale, np.where(wy > 0.4, dark, blue)) * 0.5
    save(c * (fine2[..., None] / 0.9), folder / "check.png")
    # Tied dots, none quite round, for the little sister.
    rng = np.random.default_rng(8)
    d = np.zeros((n, n))
    for i in range(4):
        for j in range(4):
            cx, cy = (i + 0.5 * (j % 2) + 0.25 + rng.normal(0, 0.035)) / 4, (j + 0.5 + rng.normal(0, 0.035)) / 4
            r = rng.uniform(0.020, 0.028)
            x, y = (xx - cx + 0.5) % 1 - 0.5, (yy - cy + 0.5) % 1 - 0.5
            a = np.arctan2(y, x)
            q = np.hypot(x, y) / (r * (1 + 0.16 * np.sin(2 * a + rng.uniform(0, 6)) + 0.08 * np.sin(5 * a)))
            d = np.maximum(d, np.clip((1.1 - q) * 4, 0, 1) * (1 - 0.55 * np.clip((0.42 - q) * 6, 0, 1)))
    green, dot = np.array([0.140, 0.300, 0.225]), np.array([0.800, 0.770, 0.640])
    save((green * (1 - d[..., None] * 0.9) + dot * d[..., None] * 0.9) * (fine[..., None] / 0.9), folder / "dots.png")
    # A thin blue stripe for the man with the newspaper.
    # For the women outside the family: a pale bud on indigo, a madder one on undyed cloth. The same hand cut both blocks.
    p2 = buti(n, 9)[..., None]
    save((np.array([0.130, 0.165, 0.300]) * (1 - p2 * 0.84) + np.array([0.760, 0.740, 0.660]) * p2 * 0.84) * (fine[..., None] / 0.9), folder / "bud.png")
    p3 = np.roll(buti(n, 23), 90, 1)[:, ::-1][..., None]
    save((np.array([0.770, 0.700, 0.560]) * (1 - p3 * 0.88) + np.array([0.480, 0.150, 0.110]) * p3 * 0.88) * (fine[..., None] / 0.9), folder / "vine.png")
    # A woven rib in two undyed yarns, to be tinted.
    r2 = (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * xx * 9)))[..., None]
    save((np.array([0.86, 0.85, 0.83]) * r2 + np.array([0.70, 0.68, 0.65]) * (1 - r2)) * (fine2[..., None] / 0.9), folder / "rib.png")
    s = 0.55 * band((xx * 6) % 1, 0.0, 0.16)[..., None]
    save((np.array([0.470, 0.560, 0.640]) * (1 - s) + np.array([0.820, 0.810, 0.770]) * s) * (fine2[..., None] / 0.9), folder / "stripe.png")


if __name__ == "__main__":
    import sys
    pictures(sys.argv[1])
