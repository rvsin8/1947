"""Eyes, lashes, brows, hair, beards, turbans, glasses. All of it is worked out on the upright head and moved with it."""
import bpy  # noqa: F401  brings mathutils with it
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import skin as S
from body import BASE, normals

SKIN = BASE.f[BASE.faces("body")]


class Part:
    """One surface: vertices, quads or triangles, UV per corner, colour per vertex, and what it is made of."""

    def __init__(self, stuff, v, f, uv, colour=None, normal=None, bone="head"):
        self.stuff, self.v, self.f = stuff, np.asarray(v, float), [tuple(int(i) for i in q) for q in f]
        self.uv = [tuple(map(tuple, c)) for c in uv]
        self.colour = np.ones((len(self.v), 4)) if colour is None else np.asarray(colour, float)
        self.normal, self.bone = normal, bone


def join(stuff, parts, bone="head"):
    v, f, uv, c, n, has, at = [], [], [], [], [], all(p.normal is not None for p in parts), 0
    for p in parts:
        v.append(p.v)
        f += [tuple(i + at for i in q) for q in p.f]
        uv += p.uv
        c.append(p.colour)
        if has:
            n.append(p.normal)
        at += len(p.v)
    return Part(stuff, np.concatenate(v), f, uv, np.concatenate(c), np.concatenate(n) if has else None, bone)


def grid(stuff, points, uv, colour=None, closed=False, bone="head", flip=False):
    """points [i][j][3], uv [i][j][2]."""
    a, b = points.shape[:2]
    f, c = [], []
    for i in range(a if closed else a - 1):
        k = (i + 1) % a
        for j in range(b - 1):
            q = [(i, j), (i, j + 1), (k, j + 1), (k, j)]
            t = [uv[i, j], uv[i, j + 1], uv[k, j + 1], uv[k, j]]
            if closed and k == 0:
                step = uv[1, j] - uv[0, j]
                t[2], t[3] = uv[i, j + 1] + step, uv[i, j] + step
            if flip:
                q, t = q[::-1], t[::-1]
            f.append([x * b + y for x, y in q])
            c.append(t)
    return Part(stuff, points.reshape(-1, 3), f, c, None if colour is None else colour.reshape(-1, 4), bone=bone)


class Head:
    def __init__(self, body, seed=5):
        self.b = body
        self.v = body.flat
        self.k = body.scale
        self.rng = np.random.default_rng(seed)
        self.n = normals(self.v, SKIN)
        top = self.v[:, 1] > self.v[BASE.verts("helper-l-eye"), 1].mean() - 0.24 * self.k
        self.f = SKIN[top[SKIN].all(1)]
        self.tree = BVHTree.FromPolygons([Vector(p) for p in self.v], self.f.tolist())
        self.el = self.v[BASE.verts("helper-l-eye")]
        self.er = self.v[BASE.verts("helper-r-eye")]
        self.mid = (self.el.mean(0) + self.er.mean(0)) / 2
        skull = self.v[np.unique(self.f)]
        skull = skull[skull[:, 1] > self.mid[1] + 0.01]
        self.back, self.front, self.crown = skull[:, 2].min(), skull[:, 2].max(), skull[:, 1].max()
        self.c = np.array([0, self.mid[1] + 0.022 * self.k, (self.back + self.front) / 2])
        self.q = S.V0 - S.MID

    def out(self, way, lift=0.0):
        """The skin of the head in direction `way` from its middle."""
        way = np.asarray(way, float)
        way = way / np.linalg.norm(way)
        hit = self.tree.ray_cast(Vector(self.c + way * 0.4), Vector(-way))
        p = np.array(hit[0]) if hit[0] is not None else self.c + way * 0.10 * self.k
        return p + way * lift

    def at(self, x, y):
        """The place on this face that stands at (x, y) from between the eyes on everybody's."""
        if not hasattr(self, "_front"):
            from scipy.interpolate import LinearNDInterpolator
            on = np.nonzero((self.q[:13380, 2] > -0.004) & (np.abs(self.q[:13380, 0]) < 0.075) & (self.q[:13380, 1] > 0.004) & (self.q[:13380, 1] < 0.060))[0]
            self._front = LinearNDInterpolator(self.q[on][:, :2], self.v[on])
        p = np.array(self._front(x, y)).reshape(3)
        if np.isnan(p[0]):
            d = np.abs(self.q[:13380, 0] - x) + np.abs(self.q[:13380, 1] - y) + 10 * (self.q[:13380, 2] < -0.02)
            p = self.v[np.argmin(d)]
        return p

    def near(self, p):
        a = self.tree.find_nearest(Vector(p))
        return np.array(a[0]), np.array(a[1])

    def scatter(self, weight, count):
        """Places on the skin, thicker where `weight` (one value per vertex) is larger. Returns point, normal, face coordinates."""
        f = self.f
        tri = np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
        a, b, c = (self.v[tri[:, i]] for i in range(3))
        area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
        w = area * weight[tri].mean(1)
        i = self.rng.choice(len(tri), count, p=w / w.sum())
        r = self.rng.random((count, 2))
        s = np.sqrt(r[:, :1])
        bc = np.concatenate([1 - s, s * (1 - r[:, 1:]), s * r[:, 1:]], 1)
        mix = lambda x: (x[tri[i]] * bc[..., None]).sum(1)
        n = mix(self.n)
        return mix(self.v), n / np.linalg.norm(n, axis=1, keepdims=True), mix(self.q)


def sphere(az, el):
    a, e = np.radians(az), np.radians(el)
    return np.stack([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)], -1)


def cards(stuff, root, way, side, length, width, tile, tone, bend=None, segments=3, lift=None, taper=0.35, bone="head", soft=None):
    """Ribbons of hair. `bend` pulls them that way as they grow; `tile` picks a column of the strand picture."""
    v, f, uv, col, nn = [], [], [], [], []
    for i in range(len(root)):
        p, d = root[i].copy(), way[i] / np.linalg.norm(way[i])
        w = side[i] - d * (side[i] @ d)
        w /= max(np.linalg.norm(w), 1e-9)
        n0 = len(v)
        step = length[i] / segments
        for s in range(segments + 1):
            t = s / segments
            half = width[i] * 0.5 * (1 - (1 - taper) * t ** 1.5)
            v += [p - w * half, p + w * half]
            u0 = tile[i] * 0.25
            uv.append(((u0 + 0.01, 1 - t), (u0 + 0.24, 1 - t)))
            g = tone[i] * (0.80 + 0.20 * t)
            col += [(g, 1, 1, 1)] * 2
            m = np.cross(w, d)
            m = m if soft is None else m * 0.35 + soft[i] * 0.65
            m /= max(np.linalg.norm(m), 1e-9)
            nn += [m, m]
            p = p + d * step
            if bend is not None:
                d = d + bend[i] / segments
                d /= np.linalg.norm(d)
        for s in range(segments):
            a = n0 + s * 2
            f.append((a, a + 1, a + 3, a + 2))
    at = 0
    flat = []
    for i in range(len(root)):
        for s in range(segments):
            a, b = uv[at + s], uv[at + s + 1]
            flat.append((a[0], a[1], b[1], b[0]))
        at += segments + 1
    return Part(stuff, v, f, flat, col, np.array(nn), bone)


# ------------------------------------------------------------------ eyes

def eyes(h, rings=13, around=26):
    parts = []
    for s, group in (("L", h.el), ("R", h.er)):
        c = (group.max(0) + group.min(0)) / 2
        r = np.linalg.norm(group - c, axis=1).mean()
        pts, uv = np.zeros((around, rings, 3)), np.zeros((around, rings, 2))
        for i in range(around):
            a = 2 * np.pi * i / around
            for j in range(rings):
                t = (j / (rings - 1)) ** 1.25 * 1.75
                bulge = 1 + 0.052 * np.exp(-(t / 0.40) ** 4)
                pts[i, j] = c + r * bulge * np.array([np.sin(t) * np.cos(a), np.sin(t) * np.sin(a), np.cos(t)])
                uv[i, j] = 0.5 + 0.5 * t / 1.75 * np.array([np.cos(a), np.sin(a)])
        p = grid("eye", pts, uv, closed=False, bone="eye." + s)
        # close the last segment by hand: the picture is round, so nothing runs on
        q = grid("eye", np.stack([pts[-1], pts[0]]), np.stack([uv[-1], uv[0]]), bone="eye." + s)
        j = join("eye", [p, q], "eye." + s)
        n = j.v - c
        j.normal = n / np.linalg.norm(n, axis=1, keepdims=True)
        # outward faces
        a, b, d = (j.v[[f[k] for f in j.f]] for k in (0, 1, 2))
        if ((np.cross(b - a, d - a) * (a - c)).sum(1)).mean() < 0:
            j.f, j.uv = [f[::-1] for f in j.f], [u[::-1] for u in j.uv]
        parts.append(j)
    return parts


def lashes(h, long=1.0):
    """MakeHuman's lash strips, which its lids already know how to carry. Returns base vertex numbers too, for the lids."""
    out = []
    for s in "lr":
        for k in (1, 2):
            g = "helper-%s-eyelashes-%d" % (s, k)
            on = BASE.faces(g)
            f, t = BASE.f[on], BASE.uv[BASE.fuv[on]]
            lo, hi = t.reshape(-1, 2).min(0), t.reshape(-1, 2).max(0)
            t = (t - lo) / (hi - lo)
            ids = np.unique(f)
            place = {i: n for n, i in enumerate(ids)}
            # The root is the rim that touches the lid.
            row = {}
            for q, c in zip(f, t):
                for i, u in zip(q, c):
                    row[i] = u
            near = {i: np.linalg.norm(h.near(h.v[i])[0] - h.v[i]) for i in ids}
            low = np.mean([near[i] for i in ids if row[i][1] < 0.3])
            high = np.mean([near[i] for i in ids if row[i][1] > 0.7])
            if low > high:
                t[..., 1] = 1 - t[..., 1]
            t = np.stack([t[..., 0], 1 - t[..., 1]], -1)
            p = Part("lash", h.v[ids], [[place[i] for i in q] for q in f], t.tolist())
            p.base = ids
            p.upper = k == 2
            out.append(p)
    return out


def brows(h, count=90, tone=1.0, long=1.0, wild=0.0, thick=1.0):
    ex = S.EYE_L[0]
    root, way, side, length, width, tile, tones, soft = [], [], [], [], [], [], [], []
    for s in (1, -1):
        t = np.sort(h.rng.random(count))
        for u in t:
            x = ex - 0.0215 + 0.0475 * u
            y = 0.0195 - 9.0 * (x - ex - 0.002) ** 2 - 0.10 * max(x - ex - 0.008, 0)
            y += h.rng.normal(0, 0.0019 * thick) * (1.0 - 0.55 * u)
            d = np.abs(h.q[:, 0] - s * x) + np.abs(h.q[:, 1] - y) + 10 * (h.q[:, 2] < 0)
            i = np.argsort(d[:13380])[:4]
            w = 1 / (d[i] + 1e-5)
            p = (h.v[i] * w[:, None]).sum(0) / w.sum()
            p, n = h.near(p)
            up = np.interp(u, [0, 0.25, 0.7, 1], [0.95, 0.45, -0.05, -0.35])
            d = np.array([s * 1.0 * (0.35 + u), up, 0.0]) + h.rng.normal(0, 0.12 + 0.35 * wild, 3)
            d = d - n * (d @ n)
            d = d / np.linalg.norm(d) + n * (0.16 + 0.35 * wild * h.rng.random())
            root.append(p + n * 0.0002)
            way.append(d)
            side.append(np.cross(n, d))
            length.append(h.k * long * h.rng.uniform(0.0055, 0.0088) * (0.8 + 0.4 * np.sin(np.pi * u)))
            width.append(h.k * h.rng.uniform(0.0016, 0.0024))
            tile.append(3)
            tones.append(tone * h.rng.uniform(0.75, 1.1))
            soft.append(n)
    n = np.array(soft)
    return cards("hair", np.array(root), np.array(way), np.array(side), length, width, tile, tones, bend=-n * 0.30, segments=2, soft=n, taper=0.6)


def strokes(h, sets, size):
    """Single hairs drawn on the skin's picture, each following the face. sets: (root, way, length, breadth in metres, darkness)."""
    import cairocffi as cairo
    scale = 2
    surface = cairo.ImageSurface(cairo.FORMAT_A8, size * scale, size * scale)
    g = cairo.Context(surface)
    g.set_line_cap(cairo.LINE_CAP_ROUND)
    f = h.f

    def place(p):
        q, n, i, _ = h.tree.find_nearest(Vector(p))
        q = np.array(q)
        v = f[i]
        w = 1 / (np.linalg.norm(h.v[v] - q, axis=1) + 1e-6) ** 2
        # Exact place within the quad, by its two triangles.
        best = None
        for t in ((0, 1, 2), (0, 2, 3)):
            a, b, c = h.v[v[list(t)]]
            e, d, r = b - a, c - a, q - a
            m = np.array([[e @ e, e @ d], [e @ d, d @ d]])
            try:
                s, u = np.linalg.solve(m, [r @ e, r @ d])
            except np.linalg.LinAlgError:
                continue
            bad = max(-s, -u, s + u - 1, 0)
            if best is None or bad < best[0]:
                best = (bad, S.UV[v[t[0]]] * (1 - s - u) + S.UV[v[t[1]]] * s + S.UV[v[t[2]]] * u)
        return q, np.array(n), best[1]

    for root, way, length, wide, dark in sets:
        p, line = np.array(root, float), []
        d = np.array(way, float)
        for k in range(5):
            q, n, uv = place(p)
            line.append(uv)
            d = d - n * (d @ n)
            d /= max(np.linalg.norm(d), 1e-9)
            p = q + d * length / 4
        a = np.array(line) * size * scale
        if np.abs(np.diff(a, axis=0)).max() > 60 * scale:
            continue
        # A pixel is about a quarter of a millimetre here.
        base = wide / 0.00024 * scale
        for k in range(4):
            g.set_source_rgba(0, 0, 0, dark * (1 - 0.18 * k))
            g.set_line_width(max(base * (1 - 0.20 * k), 0.9))
            g.move_to(*a[k])
            g.line_to(*a[k + 1])
            g.stroke()
    raw = np.ndarray((size * scale, surface.get_stride()), np.uint8, surface.get_data())[:, :size * scale].astype(float) / 255
    return raw.reshape(size, scale, size, scale).mean((1, 3))


def brow_line(x, high=0.0, lift=0.0, arch=1.0):
    """Height of a brow above the eyes, x metres outward from the middle of the eye. The inner end lies almost level with the
    peak: where it dips, a face at rest looks angry, and at a child's distance that is all one sees of it."""
    inner = np.maximum(0.003 - x, 0)
    outer = np.maximum(x - 0.006, 0)
    return 0.0190 + high - (1.6 * arch * inner ** 2 + 0.030 * inner) + lift * np.clip(inner / 0.0255, 0, 1) - 6.5 * arch * outer ** 2 - 0.085 * outer


def brow_hairs(h, count, thick=1.0, long=1.0, wild=0.0, dark=0.9, high=0.0, lift=0.0, arch=1.0, reach=1.0):
    ex, out = S.EYE_L[0], []
    for s in (1, -1):
        for u in h.rng.beta(1.10, 1.20, count):
            x = ex - 0.0225 + 0.0485 * reach * u
            y = float(brow_line(x - ex, high, lift, arch))
            band = 0.0021 * thick * np.interp(u, [0, 0.12, 0.55, 1], [0.80, 1.10, 0.85, 0.30])
            off = h.rng.normal(0, 0.55) * band
            y += off
            p = h.at(s * x, y)
            below = off / max(band, 1e-5)
            up = np.interp(u, [0, 0.15, 0.55, 1], [1.15, 0.42, 0.02, -0.34]) - 0.28 * below
            way = np.array([s * (0.35 + 0.8 * u), up, 0]) + h.rng.normal(0, 0.12 + 0.4 * wild, 3)
            faint = np.interp(u, [0, 0.16, 0.8, 1], [0.45, 1.0, 1.0, 0.55])
            out.append((p, way, h.k * long * h.rng.uniform(0.0046, 0.0080) * (0.75 + 0.35 * np.sin(np.pi * u)), h.k * h.rng.uniform(0.00016, 0.00028), dark * faint * h.rng.uniform(0.45, 1.0)))
    return out


def region_hairs(h, kind, count, way, long, dark, spread=0.2):
    w = np.zeros(len(h.v))
    w[:13380] = region(h, kind)[:13380]
    p, n, q = h.scatter(w, count)
    out = []
    for i in range(count):
        d = np.array(way(q[i]), float) + h.rng.normal(0, spread, 3)
        out.append((p[i], d, h.k * long * h.rng.uniform(0.6, 1.1), h.k * h.rng.uniform(0.00020, 0.00032), dark * h.rng.uniform(0.4, 1.0)))
    return out


def baby_hairs(h, count=520, dark=0.75, line=None):
    """The soft beginning of the hair, for those who comb it back. `line`: (steps, turns, heights) of another hairline."""
    LINE, LINE_AZ, LINE_EL = line or (globals()["LINE"], globals()["LINE_AZ"], globals()["LINE_EL"])
    out = []
    for i in range(count):
        s = 1 if i % 2 else -1
        a = h.rng.random()
        az, el = np.interp(a, LINE, LINE_AZ), np.interp(a, LINE, LINE_EL) - abs(h.rng.normal(0, 2.1))
        p = h.out(sphere(s * az, el))
        d = sphere(s * 100, np.interp(a, [0, 1], [48, 4])) - sphere(s * az, el)
        out.append((p, d + h.rng.normal(0, 0.10, 3), h.k * h.rng.uniform(0.010, 0.019), h.k * h.rng.uniform(0.00018, 0.00030), dark * h.rng.uniform(0.35, 1.0)))
    return out


# ------------------------------------------------------------------ hair of the head

# The hairline, from the parting to the front of the ear, as directions from the middle of the head.
LINE, LINE_AZ, LINE_EL = [0, 0.35, 0.62, 0.82, 1], [2, 33, 53, 66, 74], [44, 41, 26, 6, -14]


def combed(h, tone=1.0, end_az=168, end_el=(-8, -30), part=0.0, sheets=2, rows=16, cols=26, low_ear=True):
    """Parted in the middle, combed down past the ears and back to the nape."""
    parts = []
    for s in (1, -1):
        for layer in range(sheets):
            pts, uv, col = np.zeros((cols, rows, 3)), np.zeros((cols, rows, 2)), np.ones((cols, rows, 4))
            for i in range(cols):
                u = i / (cols - 1)
                if u < 0.45:
                    a = u / 0.45
                    el = 100 - 56 * a
                    start = sphere(0, el) + np.array([s * 0.012, 0, 0]) + np.array([part, 0, 0])
                else:
                    a = (u - 0.45) / 0.55
                    az = np.interp(a, LINE, LINE_AZ)
                    el = np.interp(a, LINE, LINE_EL)
                    start = sphere(s * az, el) + np.array([part * (1 - a), 0, 0])
                start = start / np.linalg.norm(start)
                via = sphere(s * np.interp(u, [0, 0.45, 1], [120, 78, 98]), np.interp(u, [0, 0.45, 1], [42, 34, -2]))
                stop = sphere(s * end_az, np.interp(u, [0, 1], end_el))
                for j in range(rows):
                    t = j / (rows - 1)
                    d = start * (1 - t) ** 2 + via * 2 * t * (1 - t) + stop * t * t
                    d = d / np.linalg.norm(d)
                    thick = (0.0010 + 0.0085 * np.sin(np.pi * min(t * 1.25 + 0.02, 1.0) ** 0.7) ** 0.8 + 0.0055 * t) * h.k
                    wave = 0.0011 * np.sin(u * 38 + 2 * np.sin(t * 4 + s) + layer) * min(1, t * 5)
                    p = h.out(d, thick + (wave + layer * 0.0016) * h.k)
                    pts[i, j] = p
                    uv[i, j] = (u * 1.6 + 0.13 * layer + (0.31 if s < 0 else 0), t * 1.0)
                    col[i, j, 0] = tone * (0.62 + 0.38 * min(1, t * 6)) * (0.92 + 0.12 * np.sin(u * 70 + 3 * t))
            parts.append(grid("comb", pts, uv, col, flip=(s > 0)))
    if end_az < 160:
        # Two plaits: the parting goes on over the crown and down to the nape, and each half is drawn round to its own side.
        for s in (1, -1):
            for layer in range(sheets):
                pts, uv, col = np.zeros((cols, rows, 3)), np.zeros((cols, rows, 2)), np.ones((cols, rows, 4))
                for i in range(cols):
                    u = i / (cols - 1)
                    start = sphere(0, 86 + 124 * u) + np.array([s * 0.010, 0, 0])
                    start = start / np.linalg.norm(start)
                    stop = sphere(s * end_az, np.interp(u, [0, 1], end_el))
                    # The first strand lies where the last of the front does, so that no skin shows between the two.
                    via = sphere(s * np.interp(u, [0, 0.4, 1], [112, 138, 162]), np.interp(u, [0, 0.4, 1], [44, 22, -30]))
                    for j in range(rows):
                        t = j / (rows - 1)
                        d = start * (1 - t) ** 2 + via * 2 * t * (1 - t) + stop * t * t
                        d = d / np.linalg.norm(d)
                        thick = (0.0012 + 0.0070 * np.sin(np.pi * min(t * 1.25 + 0.02, 1.0) ** 0.7) ** 0.8 + 0.0055 * t) * h.k
                        wave = 0.0011 * np.sin(u * 41 + 2 * np.sin(t * 4 + s) + layer) * min(1, t * 5)
                        pts[i, j] = h.out(d, thick + (wave + layer * 0.0016) * h.k)
                        uv[i, j] = (u * 1.5 + 0.17 * layer + (0.43 if s < 0 else 0), t * 0.9)
                        col[i, j, 0] = tone * (0.62 + 0.38 * min(1, t * 6)) * (0.92 + 0.12 * np.sin(u * 64 + 3 * t))
                parts.append(grid("comb", pts, uv, col, flip=(s < 0)))
    # Short hairs along the hairline, so that it does not end like a cap.
    root, way, side, soft, tones = [], [], [], [], []
    for s in (1, -1):
        for _ in range(70):
            a = h.rng.random()
            az = np.interp(a, LINE, LINE_AZ) + h.rng.normal(0, 2)
            el = np.interp(a, LINE, LINE_EL) - h.rng.uniform(0, 3.0)
            p = h.out(sphere(s * az, el))
            q, n = h.near(p)
            d = sphere(s * 100, np.interp(a, [0, 1], [38, 12])) - sphere(s * az, el) + h.rng.normal(0, 0.16, 3)
            d = d - n * (d @ n)
            root.append(q)
            way.append(d / np.linalg.norm(d) + n * 0.12)
            side.append(np.cross(n, d))
            soft.append(n)
            tones.append(tone * h.rng.uniform(0.7, 1.0))
    c = len(root)
    parts.append(cards("hair", np.array(root), np.array(way), np.array(side), h.rng.uniform(0.016, 0.036, c) * h.k, h.rng.uniform(0.004, 0.008, c) * h.k,
                       np.full(c, 3), tones, segments=2, soft=np.array(soft)))
    return parts


def plait(h, path, tone=1.0, r=0.0085, turns=7.0, rings=74, around=7):
    """Three strands laid over each other along `path` (posed places). Returned as is, bound by the assembler."""
    from scipy.interpolate import CubicSpline
    path = np.array(path, float)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    line = CubicSpline(s / s[-1], path)
    t = np.linspace(0, 1, rings)
    c = line(t)
    d = np.gradient(c, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    side = np.cross(d, np.array([0, 0, 1.0]))
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    front = np.cross(side, d)
    parts = []
    for k in range(3):
        ph = 2 * np.pi * (t * turns + k / 3)
        size = r * h.k * np.interp(t, [0, 0.1, 0.8, 1], [1.05, 1.0, 0.72, 0.5])
        mid = c + side * (np.sin(ph) * size * 0.95)[:, None] + front * (np.sin(2 * ph) * size * 0.52)[:, None]
        md = np.gradient(mid, axis=0)
        md /= np.linalg.norm(md, axis=1, keepdims=True)
        pts, uv, col = np.zeros((around + 1, rings, 3)), np.zeros((around + 1, rings, 2)), np.ones((around + 1, rings, 4))
        for i in range(around + 1):
            a = 2 * np.pi * i / around
            e1 = np.cross(md, front)
            e1 /= np.linalg.norm(e1, axis=1, keepdims=True)
            e2 = np.cross(e1, md)
            pts[i] = mid + e1 * (np.cos(a) * size * 0.86)[:, None] + e2 * (np.sin(a) * size * 0.72)[:, None]
            uv[i] = np.stack([np.full(rings, i / around * 0.35 + k * 0.3), t * 5], 1)
            col[i, :, 0] = tone * 0.95
        parts.append(grid("comb", pts, uv, col, bone="plait"))
    return parts, line


# ------------------------------------------------------------------ beards

def region(h, kind):
    x, y, z = np.abs(h.q[:, 0]), h.q[:, 1], h.q[:, 2]
    ss = S.smooth
    # Nothing grows inside the mouth.
    lips = np.where((x < 0.030) & (np.abs(y + 0.075) < 0.034) & (z < 0.006), 1.0, S._part(S.MASKS["lips"]))
    if kind == "moustache":
        w = np.exp(-((y + 0.0490 + 0.22 * np.maximum(x - 0.006, 0)) / 0.0050) ** 2) * ss(0.034, 0.013, x) * (z > 0.01)
        return w * (lips < 0.12)
    if kind == "beard":
        w = ss(-0.044, -0.056, y - 0.55 * np.maximum(x - 0.032, 0)) * ss(-0.150, -0.118, y) * ss(-0.030, -0.012, z)
        w *= 1 - 0.85 * np.exp(-(((x - 0.032) / 0.009) ** 2 + ((y + 0.050) / 0.010) ** 2))
        chin = np.exp(-((x / 0.028) ** 2 + ((y + 0.092) / 0.024) ** 2))
        return (w * (0.55 + 1.7 * chin)) * (lips < 0.10)
    if kind == "sides":
        ear = S._part(S.MASKS["ear"]) > 0.35
        rim = h.q[ear & (h.q[:, 1] < 0.03)][:, 2].max()
        return ss(rim - 0.010, rim - 0.002, z) * ss(rim + 0.013, rim + 0.001, z) * ss(-0.030, -0.006, y) * ss(0.058, 0.040, y) * (x > 0.045)


# The hairline of short hair: high at the temples, down before the ear, round it and to the nape.
CROP_AZ, CROP_EL = [0, 14, 30, 44, 55, 63, 70, 80, 110, 150, 180], [41, 42, 44, 37, 27, 12, -6, 0, -7, -20, -23]


def cropped(h, tone=1.0, long=1.0, part=0.026, rows=15, cols=30, sheets=2):
    """A man's short hair: parted at one side, laid over the crown, clipped close above the ear and at the nape."""
    parts = []
    line_az, line_el = CROP_AZ, CROP_EL
    for layer in range(sheets):
        pts, uv, col = np.zeros((cols * 2 + 1, rows, 3)), np.zeros((cols * 2 + 1, rows, 2)), np.ones((cols * 2 + 1, rows, 4))
        for i in range(cols * 2 + 1):
            az = -180 + 180 * i / cols
            el = np.interp(abs(az), line_az, line_el) + (1.3 * np.sin(az * 0.21) + 0.8 * np.sin(az * 0.83 + 1)) * (abs(az) < 60)
            edge = sphere(az, el)
            top = np.array([part, 1.0, -0.10])
            for j in range(rows):
                t = j / (rows - 1)
                d = edge * (1 - t) + top / np.linalg.norm(top) * t
                d = d / np.linalg.norm(d)
                near = 1 - np.exp(-((d[0] - part) / 0.035) ** 2) * (d[2] > 0.10) * 0.75
                side = np.clip((abs(az) - 45) / 40, 0, 1)
                lift = 0.0070 * np.exp(-((t - 0.20) / 0.16) ** 2) * (1 - side) * (0.6 + 0.4 * np.sign(az * -part))
                thick = (0.0004 + (0.0125 - 0.0080 * side) * long * np.sin(np.pi / 2 * min(1, t * (2.6 - 1.2 * side))) * near + lift * long) * h.k
                wave = (0.0013 * np.sin(az * 0.33 + 5 * t + layer * 1.7) + 0.0009 * np.sin(az * 0.9 - 9 * t)) * min(1, t * 4)
                pts[i, j] = h.out(d, thick + (wave + layer * 0.0011) * h.k)
                uv[i, j] = (i * 0.085 + 0.13 * layer, 1 - t * 0.9)
                col[i, j, 0] = tone * (0.70 + 0.30 * min(1, t * 5)) * (0.60 + 0.40 * near) * (0.93 + 0.10 * np.sin(az * 0.5 + 3 * t))
        parts.append(grid("comb", pts, uv, col, flip=True))
    root, way, side, soft, tones = [], [], [], [], []
    for _ in range(420):
        az = h.rng.uniform(-1, 1)
        az = np.sign(az) * 180 * abs(az) ** 1.5
        el = np.interp(abs(az), line_az, line_el) - h.rng.uniform(-2.0, 2.6)
        p = h.out(sphere(az, el))
        q, n = h.near(p)
        d = (np.array([0.2 * np.sign(az), 0.55, -0.7]) if abs(az) < 58 else np.array([0, -0.9, -0.35])) + h.rng.normal(0, 0.18, 3)
        d = d - n * (d @ n)
        root.append(q)
        way.append(d / np.linalg.norm(d) + n * 0.10)
        side.append(np.cross(n, d))
        soft.append(n)
        tones.append(tone * h.rng.uniform(0.7, 1.0))
    c = len(root)
    parts.append(cards("hair", np.array(root), np.array(way), np.array(side), h.rng.uniform(0.010, 0.019, c) * h.k * long, h.rng.uniform(0.004, 0.007, c) * h.k,
                       np.full(c, 3), tones, segments=2, soft=np.array(soft)))
    return parts


def moustache(h, count=260, tone=1.0, long=1.0, droop=0.45):
    w = np.zeros(len(h.v))
    w[:13380] = region(h, "moustache")[:13380]
    p, n, q = h.scatter(w, count)
    s = np.sign(q[:, 0] + h.rng.normal(0, 0.0006, count))
    x = np.abs(q[:, 0])
    d = np.stack([s * (0.32 + 15 * x), -np.full(count, droop) - 6 * x, np.full(count, 0.05)], 1) + h.rng.normal(0, 0.07, (count, 3))
    d = d - n * (d * n).sum(1, keepdims=True)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    way = d + n * 0.30
    length = h.k * long * h.rng.uniform(0.010, 0.015, count) * (0.85 + 11 * x)
    bend = -n * 0.42 + np.array([0, -0.55, 0])
    return cards("hair", p, way, np.cross(n, d), length, h.k * h.rng.uniform(0.0034, 0.0052, count), np.full(count, 1), tone * h.rng.uniform(0.72, 1.12, count),
                 bend=bend, segments=3, soft=n, taper=0.55)


def beard(h, count=900, tone=1.0, long=0.15, short=0.018, segments=3):
    w = np.zeros(len(h.v))
    w[:13380] = region(h, "beard")[:13380]
    p, n, q = h.scatter(w, count)
    # The floor of the mouth looks upward; no beard does.
    good = ~((n[:, 1] > 0.45) & (np.abs(q[:, 0]) < 0.032))
    p, n, q = p[good], n[good], q[good]
    count = len(p)
    x, y = np.abs(q[:, 0]), q[:, 1]
    chin = np.exp(-(x / 0.034) ** 2) * S.smooth(-0.058, -0.092, y)
    # Toward its upper edge a beard gets shorter and thinner; it has no border.
    edge = S.smooth(-0.046, -0.068, y - 0.55 * np.maximum(x - 0.032, 0)) * S.smooth(-0.022, 0.000, q[:, 2])
    length = h.k * (short + (long - short) * chin ** 0.8 + 0.022 * S.smooth(-0.05, -0.09, y)) * h.rng.uniform(0.62, 1.0, count) * (0.45 + 0.55 * edge)
    d = np.stack([np.sign(q[:, 0]) * (0.4 * x), np.full(count, -1.0), np.full(count, 0.20)], 1) + h.rng.normal(0, 0.07, (count, 3))
    # Under the jaw hair falls straight; projected on the skin there it would stand out sideways.
    under = np.clip(-n[:, 1:2] * 1.6, 0, 1)
    d -= n * (d * n).sum(1, keepdims=True) * 0.8 * (1 - under)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    way = d + n * (0.12 + 0.12 * edge[:, None] + 0.34 * chin[:, None]) * (1 - 0.8 * under)
    # The mass comes together below the chin.
    pull = np.stack([-q[:, 0] * 18 * (0.55 + chin), np.full(count, -1.15), -0.10 - 0.34 * chin], 1) * 0.9
    ripple = np.stack([np.sin(np.arange(count) * 2.4), np.zeros(count), np.cos(np.arange(count) * 1.7)], 1) * 0.16
    side = np.cross(n, d) + n * h.rng.normal(0, 0.55, count)[:, None]
    soft = n * 0.6 + np.array([0, -0.15, 0.55])
    soft /= np.linalg.norm(soft, axis=1, keepdims=True)
    return cards("hair", p, way, side, length, h.k * np.interp(length, [0.02, 0.13], [0.0068, 0.0135]) * h.rng.uniform(0.8, 1.25, count) * (0.55 + 0.45 * edge), np.full(count, 2),
                 tone * h.rng.uniform(0.80, 1.08, count), bend=pull + ripple, segments=segments, soft=soft, taper=0.22)


def side_hair(h, count=130, tone=1.0, long=1.0):
    w = np.zeros(len(h.v))
    w[:13380] = region(h, "sides")[:13380]
    p, n, q = h.scatter(w, count)
    d = np.array([0, -1.0, -0.25]) + h.rng.normal(0, 0.16, (count, 3))
    d -= n * (d * n).sum(1, keepdims=True)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    return cards("hair", p, d + n * 0.18, np.cross(n, d), h.k * long * h.rng.uniform(0.010, 0.018, count), h.k * h.rng.uniform(0.0035, 0.0055, count),
                 np.full(count, 1), tone * h.rng.uniform(0.7, 1.05, count), bend=-n * 0.2, segments=2, soft=n)


# ------------------------------------------------------------------ the pagri

def pagri(h, wraps=6, full=1.0, seed=3, tilt=1.0, tone=1.0, around=56, across=11):
    """Lengths of soft cotton wound round the head, each laid across the last. Round and low, with no peak and no fan:
    the everyday turban of a man of any faith in that lane."""
    rng = np.random.default_rng(seed)
    k = h.k
    parts = []
    brim_f, brim_b = h.mid[1] + 0.041 * k, h.mid[1] - 0.012 * k
    tall = h.crown + 0.034 * k * full - brim_f
    mid_z = h.c[2] - 0.004 * k
    lo_at = lambda a: brim_f * (0.5 + 0.5 * np.cos(a)) + brim_b * (0.5 - 0.5 * np.cos(a)) + 0.004 * k * np.sin(a) ** 2
    # The brim sinks toward the nape but the crown does not: measured from the brim, the back is the taller side. (It was
    # once as tall as the front, and a standing child looked down on an old man's bare skull.)
    tall_at = lambda a: brim_f + tall - lo_at(a)
    skull = {}

    def under(a, y):
        key = (round(a, 4), round(y, 3))
        if key not in skull:
            d = np.array([np.sin(a), 0.0, np.cos(a)])
            hit = h.tree.ray_cast(Vector(np.array([0, min(y, h.crown - 0.045 * k), mid_z]) + d * 0.4), Vector(-d))
            skull[key] = (0.4 - hit[3]) if hit[0] is not None else 0.075 * k
        return skull[key]

    def surface(a, y, out):
        """A point of the turban's roundness: hugs the brow below, swells above the ears, closes in a low dome."""
        lo = lo_at(a)
        u = np.clip((y - lo) / tall_at(a), 0, 1.0)
        swell = (0.0035 + 0.0315 * full * S.smooth(0.0, 0.42, u)) * k
        r = max(under(a, lo + 0.45 * (y - lo)), 0.070 * k) + swell
        dome = np.sqrt(max(1 - max(u - 0.42, 0) ** 2 / 0.58 ** 2, 0))
        return (r * dome ** 0.92 + out * (0.4 + 0.6 * dome))

    # The stuffing beneath, never to be seen through.
    rows = 16
    pts, uv, col = np.zeros((48, rows, 3)), np.zeros((48, rows, 2)), np.ones((48, rows, 4))
    for i in range(48):
        a = 2 * np.pi * i / 48
        for j in range(rows):
            u = np.sin(np.pi / 2 * j / (rows - 1)) if j else 0
            y = lo_at(a) + tall_at(a) * u * 0.96
            crease = 0.0020 * np.sin(a * 5 + 5 * u + seed) * np.sin(np.pi * u)
            r = max(surface(a, y, -0.0035 * k) + crease * k, 0)
            pts[i, j] = (np.sin(a) * r, y - 0.0015 * k, mid_z + np.cos(a) * r)
            uv[i, j] = (a * 0.10, u * 0.2)
            col[i, j, 0] = tone * (0.88 + 0.10 * np.sin(a * 5 + 5 * u + seed) * np.sin(np.pi * u))
    parts.append(grid("cloth", pts, uv, col, closed=True))
    along = 0.0
    for w in range(wraps):
        u = w / (wraps - 1)
        # The first goes level round the brow; the rest cross over the forehead, now from the left, now from the right.
        lean = 0.0 if w == 0 else (1 if w % 2 else -1) * tilt * rng.uniform(0.85, 1.15) * (0.030 - 0.010 * u)
        turn_at = rng.uniform(-0.30, 0.30)
        wide = (0.052 if w == 0 else rng.uniform(0.050, 0.060) * (1 - 0.18 * u)) * k
        middle = (0.022 + 0.066 * u ** 0.92) * k * (0.6 + 0.4 * full)
        ph = rng.uniform(0, 6, 5)
        folds = rng.uniform(3.2, 4.4)
        pts, uv, col = np.zeros((around, across, 3)), np.zeros((around, across, 2)), np.ones((around, across, 4))
        for i in range(around):
            a = 2 * np.pi * i / around
            lo = lo_at(a)
            back = tall_at(a) / tall
            centre = lo + middle * back + lean * k * np.sin(a + turn_at) * 1.0 + 0.0025 * k * np.sin(2 * a + ph[0])
            here = wide * (1 + 0.14 * np.sin(a * 2 + ph[4]))
            for j in range(across):
                b = j / (across - 1)
                y = min(max(centre + (b - 0.5) * here, lo - 0.001 * k), lo + tall_at(a) * 0.965)
                # A soft roll below, long flat pleats, and the upper edge running in under what follows.
                edge = np.clip(b / 0.10, 0, 1) ** 0.5 * np.clip((1 - b) / 0.22, 0, 1) ** 0.7
                phase = folds * (b + 0.13 * np.sin(a * 1.3 + ph[1]) + 0.05 * np.sin(3 * a + ph[2]))
                saw = phase - np.floor(phase)
                pleat = (saw ** 0.65 if saw < 0.86 else (1 - saw) / 0.14) * (0.75 + 0.25 * np.sin(2 * a + ph[3]))
                out = (-0.0028 + 0.0052 * edge + 0.0026 * pleat * edge + 0.0010 * w * edge) * k
                r = max(surface(a, y, out), 0)
                pts[i, j] = (np.sin(a) * r, y, mid_z + np.cos(a) * r)
                uv[i, j] = (along + a * 0.115 * k, b * 0.20)
                col[i, j, 0] = tone * (0.74 + 0.26 * edge) * (0.86 + 0.14 * pleat)
        along += 0.73
        parts.append(grid("cloth", pts, uv, col, closed=True))
    # Seen from above, which is how a standing child sees an old man on his bed, the last length is tucked across the crown.
    # It lies on what is there: its height is felt for from above, evened out, and its rim let into the folds.
    tops = join("cloth", parts[1:])
    below = BVHTree.FromPolygons([Vector(q) for q in tops.v], tops.f)
    rows2, ring = 13, 40
    turn = rng.uniform(-0.5, 0.5)
    spots, high = np.zeros((ring, rows2, 2)), np.full((ring, rows2), np.nan)

    def felt(x, zz):
        hit = below.ray_cast(Vector((x, h.crown + 0.2, zz)), Vector((0, -1, 0)))
        # What is further down than the shoulder of the turban is the inside of it.
        return hit[0][1] if hit[0] is not None and hit[0][1] > brim_b + 0.62 * tall else np.nan

    for i in range(ring):
        a = 2 * np.pi * i / ring
        span = 0.050 * k
        while span < 0.115 * k and np.isnan(felt(np.sin(a) * span, mid_z + np.cos(a) * span)):
            span += 0.003 * k
        span += 0.014 * k
        for j in range(rows2):
            r = span * (1 - j / (rows2 - 1))
            spots[i, j] = np.sin(a) * r, mid_z + np.cos(a) * r
            high[i, j] = felt(*spots[i, j])
    rim = high[:, 0]
    rim[np.isnan(rim)] = np.nanmean(rim)
    floor_ = np.where(np.isnan(high), -1, high)
    t = np.linspace(0, 1, rows2)[None]
    high = rim[:, None] * (1 - t) + rim.mean() * t + 0.013 * k * (1 - (1 - t) ** 2)
    for _ in range(12):
        near = 0.25 * (np.roll(high, 1, 0) + np.roll(high, -1, 0)) + 0.25 * (np.pad(high, ((0, 0), (1, 0)), "edge")[:, :-1] + np.pad(high, ((0, 0), (0, 1)), "edge")[:, 1:])
        high[:, 1:] = np.maximum(near, floor_ + 0.0012 * k)[:, 1:]
        high[:, -1] = high[:, -2].mean()
    pts, uv, col = np.zeros((ring, rows2, 3)), np.zeros((ring, rows2, 2)), np.ones((ring, rows2, 4))
    for i in range(ring):
        for j in range(rows2):
            t = j / (rows2 - 1)
            x, zz = spots[i, j]
            fold = np.sin((x * np.cos(turn) + (zz - mid_z) * np.sin(turn)) / (0.0100 * k)) * np.clip((1 - t) * 4, 0, 1)
            pts[i, j] = (x, high[i, j] + (0.0024 - 0.0060 * (1 - t) ** 5 + 0.0009 * fold) * k, zz)
            uv[i, j] = (x + 0.2, zz + 0.5)
            col[i, j, 0] = tone * (0.90 + 0.09 * fold) * (0.80 + 0.20 * S.smooth(1.0, 0.78, 1 - t))
    parts.append(grid("cloth", pts, uv, col, closed=True))
    p = join("cloth", parts)
    a, b, c = (p.v[[f[i] for f in p.f]] for i in (0, 1, 2))
    if ((np.cross(b - a, c - a) * (a - h.c)).sum(1)).mean() < 0:
        p.f, p.uv = [f[::-1] for f in p.f], [t[::-1] for t in p.uv]
    return p


def glasses(h, r=0.0205):
    parts = []
    k = h.k
    for s, e in ((1, h.el.mean(0)), (-1, h.er.mean(0))):
        c = e + np.array([s * 0.0015, -0.001, 0.0265]) * k
        ring = np.array([[np.cos(a) * r * k, np.sin(a) * r * 0.96 * k, -0.0025 * k * np.cos(a) ** 2] for a in np.linspace(0, 2 * np.pi, 29)[:-1]]) + c
        parts.append(tube("steel", np.concatenate([ring, ring[:1]]), 0.00085 * k))
        ear = h.v[:13380][np.argmax(np.where(h.q[:13380, 1] > -0.02, h.v[:13380, 0] * s, -1))]
        parts.append(tube("steel", np.array([c + np.array([s * r * k, 0.003 * k, -0.002 * k]), c + np.array([s * (r + 0.006) * k, 0.004 * k, -0.012 * k]),
                                             [ear[0] * 0.90, c[1] + 0.004 * k, (c[2] + ear[2]) / 2 + 0.004], [ear[0] * 0.86, c[1] + 0.003 * k, ear[2] - 0.004 * k]]), 0.0007 * k))
    a, b = h.el.mean(0), h.er.mean(0)
    parts.append(tube("steel", np.array([a + np.array([-(r - 0.0015) * k, 0.004 * k, 0.0265 * k]), (a + b) / 2 + np.array([0, 0.0075 * k, 0.0305 * k]), b + np.array([(r - 0.0015) * k, 0.004 * k, 0.0265 * k])]), 0.0008 * k))
    return join("steel", parts)


def tube(stuff, line, r, around=6, bone="head"):
    line = np.asarray(line, float)
    d = np.gradient(line, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    ref = np.array([0, 0, 1.0]) if abs(d[:, 2]).mean() < 0.8 else np.array([0, 1.0, 0])
    a = np.cross(d, ref)
    a /= np.linalg.norm(a, axis=1, keepdims=True)
    b = np.cross(a, d)
    t = np.linspace(0, 2 * np.pi, around + 1)
    pts = np.stack([line + a * np.cos(x) * r + b * np.sin(x) * r for x in t])
    uv = np.stack(np.meshgrid(np.linspace(0, 1, around + 1), np.arange(len(line)) * 0.01, indexing="ij"), 2)
    return grid(stuff, pts, uv, bone=bone)


# ------------------------------------------------------------------ pictures for hair and eyes

def pictures(folder):
    """The strand sheet (four kinds of hair side by side), the combed hair and the iris."""
    import cairocffi as cairo
    from pathlib import Path
    from PIL import Image
    folder = Path(folder)
    W, H = 512, 512
    rng = np.random.default_rng(12)
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    g = cairo.Context(surface)
    g.set_line_cap(cairo.LINE_CAP_ROUND)

    def hairs(tile, count, thick, wander, reach, clump):
        g.save()
        g.rectangle(tile * 128 + 2, 0, 124, H)
        g.clip()
        for i in range(count):
            x0 = tile * 128 + 64 + rng.uniform(-1, 1) * 54
            x1 = tile * 128 + 64 + (x0 - tile * 128 - 64) * (1 - clump) + rng.uniform(-1, 1) * wander
            tip = H * rng.uniform(reach, 1.0)
            tone = rng.uniform(0.55, 1.0)
            bow = rng.uniform(-1, 1) * wander * 0.8
            for s in range(18):
                a, b = s / 18, (s + 1) / 18
                f = lambda t: (x0 + (x1 - x0) * t + bow * np.sin(np.pi * t), t * tip)
                g.set_line_width(max(thick * (1 - 0.8 * a), 0.6))
                g.set_source_rgba(tone, tone, tone, 1)
                g.move_to(*f(a))
                g.line_to(*f(b))
                g.stroke()
        g.restore()

    hairs(0, 60, 5.0, 10, 0.75, 0.2)
    hairs(1, 15, 7.0, 16, 0.65, 0.30)
    hairs(2, 60, 3.8, 22, 0.55, 0.50)
    hairs(3, 9, 6.5, 22, 0.55, 0.25)
    raw = np.ndarray((H, W, 4), np.uint8, surface.get_data())[..., [2, 1, 0, 3]].astype(float) / 255
    a = raw[..., 3:].copy()
    rgb = np.where(a > 0.02, raw[..., :3] / np.maximum(a, 0.02), 0.8)
    from scipy import ndimage
    w = ndimage.distance_transform_edt(a[..., 0] < 0.3, return_distances=False, return_indices=True)
    rgb = rgb[w[0], w[1]]
    # No hair begins with a cut edge.
    a *= S.smooth(0.0, 0.16, (np.arange(H) + 0.5) / H)[:, None, None]
    Image.fromarray((np.concatenate([rgb, a], 2) * 255).astype(np.uint8)).save(folder / "hair.png")
    # Combed hair: long strands, a little uneven, v runs along them.
    n = 512
    lanes = rng.random((n, 4))
    y = np.linspace(0, 1, n)[:, None]
    x = np.arange(n)[None]
    shift = 5 * np.sin(2 * np.pi * (y + 0.2)) + 3 * np.sin(2 * np.pi * (2 * y + 0.7))
    tone = 0
    for f, amp in ((1, 0.42), (3, 0.30), (9, 0.28)):
        base = rng.random(n // f + 2)
        base[-1] = base[0]
        at = ((x + shift * (1 + f * 0.1)) % n) / f
        i = np.floor(at).astype(int) % (n // f)
        fr = at - np.floor(at)
        fr = fr * fr * (3 - 2 * fr)
        tone = tone + amp * (base[i] * (1 - fr) + base[(i + 1) % (n // f)] * fr)
    tone = tone / tone.max()
    Image.fromarray((np.repeat((0.35 + 0.65 * tone)[..., None], 3, 2) * 255).astype(np.uint8)).save(folder / "comb.png")
    dx = (np.roll(tone, -1, 1) - np.roll(tone, 1, 1)) * 1.6
    nm = np.stack([-dx, np.zeros_like(dx), np.ones_like(dx)], 2)
    nm /= np.linalg.norm(nm, axis=2, keepdims=True)
    Image.fromarray(((nm * 0.5 + 0.5) * 255).astype(np.uint8)).save(folder / "comb_normal.png")
    # Lashes.
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, 512, 128)
    g = cairo.Context(surface)
    for i in range(46):
        x0 = 6 + 500 * (i + rng.uniform(0, 0.9)) / 46
        lean = (x0 / 512 - 0.42) * 46 + rng.uniform(-5, 5)
        tall = 128 * (0.50 + 0.42 * np.sin(np.pi * np.clip(x0 / 512 * 0.9 + 0.08, 0, 1))) * rng.uniform(0.75, 1.0)
        g.move_to(x0 - 1.7, 0)
        g.curve_to(x0 - 1.5, tall * 0.5, x0 + lean * 0.5, tall * 0.8, x0 + lean, tall)
        g.curve_to(x0 + lean * 0.5 + 1.5, tall * 0.75, x0 + 1.6, tall * 0.5, x0 + 1.8, 0)
        g.set_source_rgba(0.05, 0.035, 0.03, 1)
        g.fill()
    raw = np.ndarray((128, 512, 4), np.uint8, surface.get_data())[..., 3]
    im = np.zeros((128, 512, 4), np.uint8)
    im[..., :3] = (18, 13, 11)
    im[..., 3] = raw
    Image.fromarray(im).save(folder / "lash.png")
    # The eye. Radius 1 of the picture is 1.75 rad from the pole; the iris is about 0.49 rad wide.
    n = 512
    yy, xx = np.mgrid[0:n, 0:n]
    x, y = (xx + 0.5) / n * 2 - 1, (yy + 0.5) / n * 2 - 1
    r, a = np.hypot(x, y) * 1.75, np.arctan2(y, x)
    lanes = sum(np.sin(a * f + p) * w for f, p, w in ((23, 0.3, 0.5), (41, 1.9, 0.35), (67, 4.0, 0.25), (97, 2.2, 0.2)))
    iris_r, pupil = 0.468, 0.168
    t = np.clip((r - pupil) / (iris_r - pupil), 0, 1)
    brown = np.array([0.150, 0.074, 0.038]) * (1 + 0.24 * lanes[..., None] * (0.4 + 0.6 * t[..., None]))
    brown = brown * (1.05 + 0.55 * np.exp(-((t - 0.30) / 0.20) ** 2))[..., None]
    brown = brown * (1 - 0.72 * S.smooth(0.72, 1.0, t))[..., None]
    white = np.array([0.800, 0.745, 0.685]) * np.ones((n, n, 1))
    vein = S.fbm(np.stack([x * 9, y * 9, x * 0], -1), 4, 8)
    vessels = np.exp(-(np.abs(vein) / 0.022) ** 1.3) * S.smooth(0.74, 1.30, r)
    white = white * (1 - 0.20 * vessels[..., None] * np.array([0.25, 1.0, 1.0]))
    white = white * (1 - 0.22 * S.smooth(0.75, 1.55, r)[..., None] * np.array([0.35, 1.0, 1.1]))
    white = white * (1 - 0.10 * np.exp(-((r - 0.56) / 0.07) ** 2))[..., None]
    edge = S.smooth(iris_r - 0.022, iris_r + 0.026, r)[..., None]
    c = brown * (1 - edge) + white * edge
    c = c * (1 - 0.94 * S.smooth(pupil + 0.020, pupil - 0.012, r))[..., None]
    Image.fromarray((np.clip(c, 0, 1)[::-1] * 255).astype(np.uint8)).save(folder / "eye.png")
