"""Clothes, cut from straight pieces of cloth as they were, put on, and let fall.

A kurta or kameez is two flat panels, front and back, sewn along the shoulders, the sleeves and the sides
down to the slits. UV is the place on the flat cloth in metres, so weave, print and border lie as they would on
the bolt. The person puts it on with the arms out, and lowers them while Blender's cloth solver runs.
"""
import bpy
import numpy as np
from scipy.spatial import cKDTree

import mh
import rig as R
import see
from body import BASE, normals
from stance import BED, SEATED

SKIN = BASE.f[BASE.faces("body")]


def no_hands(body):
    w = body.rig.w
    hand = np.zeros(len(w))
    for n, i in body.rig.index.items():
        if n.startswith(("hand", "f1", "f2", "f3", "f4", "f5")):
            hand += w[:, i]
    return SKIN[hand[SKIN].max(1) < 0.35]


def _thin(body, v, share):
    """The body drawn in toward its bones, so that nobody has to be squeezed into a sleeve."""
    n = normals(v, SKIN)
    return v - n * share


def movement(body, steps=9):
    """The body from arms out to standing: a list of vertex arrays."""
    start = {**body.pose, **R.t_pose(body.rig), "spine": (0, 0, 0), "chest": (0, 0, 0), "ribs": (0, 0, 0), "neck": (0, 0, 0), "head": (0, 0, 0),
             "clavicle.L": (0, 0, 0), "clavicle.R": (0, 0, 0)}
    end = body.pose
    out = []
    turned = body.world["hips"]
    for s in R.SIDES:
        start["wrist." + s] = turned[:3, :3] @ start["wrist." + s] + turned[:3, 3]
    first = body.rig.solve(start)
    h0, _ = body.rig.joints(first)
    h1 = body.heads
    for i in range(steps):
        u = i / (steps - 1)
        u = u * u * (3 - 2 * u)
        pose = {}
        for k in ("hips", "spine", "chest", "ribs", "neck", "head", "clavicle.L", "clavicle.R", "move"):
            pose[k] = np.array(end.get(k, (0, 0, 0)), float) * (1 if k in ("hips", "move") else u)
        for s in R.SIDES:
            k = 1 if s == "L" else -1
            for joint in ("ankle.", "toe_out.", "heel.", "knee."):
                if joint + s in end:
                    pose[joint + s] = end[joint + s]
            a = h0["hand." + s] - h0["upperarm." + s]
            b = h1["hand." + s] - h1["upperarm." + s]
            la, lb = np.linalg.norm(a), np.linalg.norm(b)
            a, b = a / la, b / lb
            t = np.arccos(np.clip(a @ b, -1, 1))
            way = (np.sin((1 - u) * t) * a + np.sin(u * t) * b) / max(np.sin(t), 1e-6)
            base = h0["upperarm." + s] * (1 - u) + h1["upperarm." + s] * u
            pose["wrist." + s] = base + way * (la * (1 - u) + lb * u)
            pose["elbow." + s] = np.array(start["elbow." + s]) * (1 - u) + np.array(end["elbow." + s]) * u
        pose["fingers"] = {"all": (6, 8, 6)}
        # The hand first goes where the falling arm takes it, and turns to its own place only toward the end.
        free = body.rig.solve(pose)
        for s in R.SIDES:
            now = free["hand." + s][:3, :3] @ body.rig.hand_frame[s]
            pb = end["palm." + s]
            k = u ** 2
            pose["palm." + s] = tuple(now[:, j] * (1 - k) + np.array(pb[j]) / np.linalg.norm(pb[j]) * k for j in (0, 1))
        out.append(body.rig.bend(body.rig.solve(pose)))
    return out


def start_world(body):
    pose = {**body.pose, **R.t_pose(body.rig)}
    for k in ("spine", "chest", "ribs", "neck", "head", "clavicle.L", "clavicle.R"):
        pose[k] = (0, 0, 0)
    turned = body.world["hips"]
    for s in R.SIDES:
        pose["wrist." + s] = turned[:3, :3] @ pose["wrist." + s] + turned[:3, 3]
    return body.rig.solve(pose)


def sit_down(body, arms=6, sit=9):
    """From arms out, standing before the seat, to sitting on it."""
    up = body.standing
    first = movement(up, arms)
    end = body.pose
    begin = dict(up.pose)
    f = begin.pop("fingers")
    back = np.array([0, 0, 0.40 * body.scale if SEATED[body.stance] == "bed" else 0.0])
    frames = [v + back for v in first]
    free = up.rig.joints(up.world)[0]
    for i in range(1, sit + 1):
        u = i / sit
        u = u * u * (3 - 2 * u)
        pose = {"fingers": f}
        for k in ("hips", "spine", "chest", "ribs", "neck", "head", "clavicle.L", "clavicle.R"):
            pose[k] = np.array(begin.get(k, (0, 0, 0)), float) * (1 - u) + np.array(end.get(k, (0, 0, 0)), float) * u
        pose["spine"] = pose["spine"] + np.array([14, 0, 0]) * np.sin(np.pi * u)
        pose["move"] = (np.array(begin.get("move", (0, 0, 0)), float) + back) * (1 - u) + np.array(end["move"]) * u
        for s in R.SIDES:
            side = 1 if s == "L" else -1
            a, b = np.array(begin["ankle." + s], float) + back, np.array(end["ankle." + s], float)
            pose["ankle." + s] = a * (1 - u) + b * u + np.array([0.10 * side * body.scale, 0.03, 0.05]) * np.sin(np.pi * u) * (SEATED[body.stance] == "ground")
            pose["knee." + s] = np.array(begin.get("knee." + s, (0, 0, 1)), float) * (1 - u) + np.array(end["knee." + s], float) * u
            pose["toe_out." + s] = begin.get("toe_out." + s, 0) * (1 - u) + end.get("toe_out." + s, 0) * u
            if "sole." + s in end:
                toe, top = (np.array(x, float) for x in end["sole." + s])
                out = np.radians(begin.get("toe_out." + s, 0))
                pose["sole." + s] = (np.array([np.sin(out), 0, np.cos(out)]) * (1 - u) + toe * u, np.array([0, 1.0, 0]) * (1 - u) + top * u)
            pose["wrist." + s] = (np.array(begin["wrist." + s], float) + back) * (1 - u) + np.array(end["wrist." + s], float) * u + np.array([0.05 * side, 0, 0.10]) * np.sin(np.pi * u)
            pose["elbow." + s] = np.array(begin["elbow." + s], float) * (1 - u) + np.array(end["elbow." + s], float) * u
            pose["palm." + s] = tuple(np.array(begin["palm." + s][j], float) * (1 - u) + np.array(end["palm." + s][j], float) * u for j in (0, 1))
        frames.append(body.rig.bend(body.rig.solve(pose)))
    return frames


def seat(body):
    """What is sat on, as something for cloth to lie on."""
    if SEATED[body.stance] == "bed":
        x, zz, y = np.linspace(-0.62, 0.62, 14), np.linspace(-0.62, 0.17, 10), BED
    else:
        x, zz, y = np.linspace(-0.62, 0.62, 14), np.linspace(-0.55, 0.65, 14), 0.0
    v = np.array([(a, y, b) for a in x for b in zz])
    n = len(zz)
    f = np.array([(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(len(x) - 1) for j in range(n - 1)])
    return v, f


class Piece:
    """Vertices, quads, flat coordinates; `pin` holds a vertex, `edge` names its place at a rim."""

    def __init__(self, v, f, uv, pin=None, part=None):
        self.v, self.f, self.uv = np.asarray(v, float), np.asarray(f, int), np.asarray(uv, float)
        self.pin = np.zeros(len(self.v)) if pin is None else np.asarray(pin, float)
        self.part = np.zeros(len(self.v), int) if part is None else np.asarray(part, int)


def tunic(body, start, hem, ease=0.085, flare=0.07, sleeve=0.95, cuff=0.078, upper=0.115, slit=0.30, neck=(0.072, 0.060, 0.020),
          placket=0.17, step=0.0135):
    """start: the body with its arms out. hem: height of the lower edge. sleeve: share of the arm that is covered."""
    h, _ = body.rig.joints(start_world(body))
    skin = start[np.unique(SKIN)]
    shoulder = h["upperarm.L"]
    wrist = h["hand.L"][0]
    arm_y = h["forearm.L"][1]
    end = shoulder[0] + (wrist - shoulder[0]) * sleeve
    chest_y = shoulder[1] - 0.16 * body.scale * 1.0
    trunk = skin[(abs(skin[:, 1] - chest_y) < 0.03) & (abs(skin[:, 0]) < shoulder[0] * 1.02)]
    half = trunk[:, 0].max() + ease * 0.5
    hips = skin[(abs(skin[:, 1] - h["thigh.L"][1]) < 0.06) & (abs(skin[:, 0]) < shoulder[0] * 1.5)]
    half_hip = max(half, hips[:, 0].max() + ease * 0.45)
    front, back = trunk[:, 2].max(), trunk[:, 2].min()
    belly = skin[(skin[:, 1] < chest_y) & (skin[:, 1] > h["thigh.L"][1] - 0.05) & (abs(skin[:, 0]) < shoulder[0])]
    deep = max(front, belly[:, 2].max()), min(back, belly[:, 2].min())

    # The line along the shoulder and the upper side of the arm, a finger above the skin.
    xs = np.linspace(0, end, 60)
    top = []
    for x in xs:
        near = skin[(abs(skin[:, 0] - x) < 0.018) & (skin[:, 1] > arm_y - 0.03)]
        near = near[near[:, 1] < h["neck"][1] - 0.004 * body.scale] if x < 0.10 else near
        top.append(near[:, 1].max() if len(near) else arm_y + 0.03)
    top = np.array(top)
    # From the root of the neck outward the shoulder seam is straight.
    root = np.interp(neck[0], xs, top)
    top = np.where(xs < neck[0], root, top)
    top = np.convolve(np.pad(top, 3, "edge"), np.ones(7) / 7, "valid") + 0.010

    def top_at(x):
        return np.interp(abs(x), xs, top)

    def under(x):
        x = abs(x)
        u = np.clip((x - half) / (end - half), 0, 1)
        return top_at(x) - (upper * (1 - u) + cuff * u) * 2.0

    pit = under(half)
    n_s = max(6, int(round((top_at(half) - pit) / step)))
    cols_t = 2 * int(round(half / step))
    cols_s = int(round((end - half) / step))
    xt = np.linspace(-half, half, cols_t + 1)
    xr = np.linspace(half, end, cols_s + 1)[1:]
    x_all = np.concatenate([-xr[::-1], xt, xr])
    n_low = int(round((pit - hem) / step))

    v, uv, part, index = [], [], [], {}
    zmid = {}

    def z_at(x, y, side):
        ax = abs(x)
        in_sleeve = np.clip((ax - half * 0.80) / (half * 0.42), 0, 1)
        in_sleeve = in_sleeve * in_sleeve * (3 - 2 * in_sleeve) * (1.0 if y > pit else np.clip(1 - (pit - y) / 0.05, 0, 1))
        t, u = top_at(x), under(max(ax, half))
        # Trunk: an oval around the body. Sleeve: an oval around the arm.
        w = half + (half_hip * (1 + flare) - half) * np.clip((pit - y) / max(pit - hem, 0.01), 0, 1) if y < pit else half * 1.04
        f = np.sqrt(max(1 - (ax / w) ** 2.6, 0)) if ax < w else 0
        rise = np.clip((t - y) / 0.10, 0, 1)
        f *= np.sqrt(1 - (1 - rise) ** 2)
        mid = (deep[0] + deep[1]) / 2
        depth = (deep[0] - deep[1]) / 2 + 0.045
        arm_z = h["forearm.L"][2] if ax > half else shoulder[2]
        c, r = (t + u) / 2, (t - u) / 2
        g = np.sqrt(max(1 - ((y - c) / r) ** 2, 0)) if y >= u else 0
        arm = arm_z + side * max(g, 0.55 * f) * r * 0.95
        trunk_z = mid + (arm_z - mid) * (1 - f) * 0.6 + side * f * depth
        return trunk_z * (1 - in_sleeve) + arm * in_sleeve

    def point(side, i, j):
        """i: column over the whole breadth. j: row, 0 at the shoulder, n_s at the pit, more toward the hem."""
        x = x_all[i]
        trunk_col = cols_s <= i <= cols_s + cols_t
        seam = j == 0 or (j == n_s and not trunk_col) or (trunk_col and j >= n_s and i in (cols_s, cols_s + cols_t) and j < n_s + n_low - int(slit / step))
        key = ("seam" if seam else side, i, j)
        if key in index:
            return index[key]
        if j <= n_s:
            lo = under(max(abs(x), half))
            y = top_at(x) + (lo - top_at(x)) * j / n_s
        else:
            u = (j - n_s) / n_low
            y = pit + (hem - pit) * u
            grow = np.interp(y, [hem, h["thigh.L"][1], pit], [half_hip * (1 + flare), half_hip, half])
            x = x * grow / half
        s = 1 if side == "front" else -1
        z = z_at(x, y, s) if not seam else (z_at(x, y, 1) + z_at(x, y, -1)) / 2
        index[key] = len(v)
        v.append((x, y, z))
        uv.append((x + (0 if side == "front" else 3.0), y))
        part.append(0 if trunk_col else (1 if x > 0 else 2))
        return index[key]

    faces = []
    neck_y = top_at(0.05)
    for side in ("front", "back"):
        drop = neck[1] if side == "front" else neck[2]
        for i in range(len(x_all) - 1):
            trunk_col = cols_s <= i < cols_s + cols_t
            for j in range(n_s + n_low):
                if j >= n_s and not trunk_col:
                    continue
                xm = (x_all[i] + x_all[i + 1]) / 2
                ym = np.interp((j + 0.5) / n_s, [0, 1], [top_at(xm), pit]) if j < n_s else 0
                if j < n_s:
                    e = (abs(xm) / neck[0]) ** 2 + (max(neck_y + 0.02 - ym, 0) / (drop + 0.02)) ** 2
                    if e < 1.0 and ym > neck_y - drop:
                        continue
                if side == "front" and placket and abs(xm) < step * 0.55 and j * step < drop + placket and j < n_s + 3:
                    # The opening at the breast stays a slit: the two edges are not sewn here.
                    pass
                q = [point(side, i, j), point(side, i, j + 1), point(side, i + 1, j + 1), point(side, i + 1, j)]
                faces.append(q if side == "front" else q[::-1])
    p = Piece(v, faces, uv, part=part)
    used = np.unique(p.f)
    new = -np.ones(len(p.v), int)
    new[used] = np.arange(len(used))
    p.v, p.uv, p.pin, p.part, p.f = p.v[used], p.uv[used], p.pin[used], p.part[used], new[p.f]
    # Each face takes its own flat coordinates: a seam belongs to two pieces of cloth.
    p.fuv = np.stack([np.stack([p.v[q][:, 0], p.v[q][:, 1]], 1) for q in p.f])
    return p


def legs(body, start, top, cuff_y, wide=0.150, ankle=0.066, step=0.0135):
    """Loose trousers, a pair of tubes gathered at the foot. The upper end is under the shirt."""
    v, f, uv, pin, part = [], [], [], [], []
    h = body.rig.head
    for k, s in enumerate(R.SIDES):
        sign = 1 if s == "L" else -1
        hip, knee, foot = h["thigh." + s], h["shin." + s], h["foot." + s]
        rows = int(round((top - cuff_y) / step))
        cols = int(round(2 * np.pi * wide / step))
        at = len(v)
        for j in range(rows + 1):
            y = top + (cuff_y - top) * j / rows
            c = np.array([np.interp(y, [foot[1], knee[1], hip[1]], [q[i] for q in (foot, knee, hip)]) for i in (0, 2)])
            # Straight almost to the ankle, then drawn together into the narrow band.
            u = np.clip((y - cuff_y) / 0.10, 0, 1)
            # Fullest at the calf; close to the body where the shirt lies over it.
            high = np.clip((y - (knee[1] + 0.06)) / max(top - knee[1] - 0.06, 0.01), 0, 1)
            body_r = body.scale * 0.092
            r = ankle + (wide * (1 - high) + body_r * high - ankle) * np.sqrt(1 - (1 - u) ** 2)
            for i in range(cols):
                a = 2 * np.pi * i / cols
                pleat = 1 + 0.10 * np.sin(a * 11 + s.__hash__() % 7) * (1 - u) * (u > 0)
                x = c[0] + np.sin(a) * r * pleat
                if x * sign < 0.006:
                    x = sign * 0.006
                v.append((x, y, c[1] + np.cos(a) * r * pleat))
                uv.append((a * wide + 6 * k, y))
                pin.append(1.0 if j == 0 else (1.0 if j >= rows - 1 else 0.0))
                part.append(k + 1)
        for j in range(rows):
            for i in range(cols):
                a, b = at + j * cols + i, at + j * cols + (i + 1) % cols
                f.append((a, a + cols, b + cols, b))
    p = Piece(v, f, uv, pin, part)
    p.fuv = np.array([[p.uv[q[0]], p.uv[q[1]], (p.uv[q[0]][0] + step, p.uv[q[1]][1]), (p.uv[q[0]][0] + step, p.uv[q[0]][1])] for q in p.f])
    return p


def wrap(body, start, waist, hem, turns=1.42, ease=0.030, flare=0.20, step=0.0145, begin=0.62):
    """A length of cloth laid round the hips and tucked in at the front, the free edge falling before the left leg."""
    skin = start[np.unique(SKIN)]
    near = skin[(abs(skin[:, 1] - waist) < 0.03) & (abs(skin[:, 0]) < 0.30)]
    mid = np.array([(near[:, 0].max() + near[:, 0].min()) / 2, (near[:, 2].max() + near[:, 2].min()) / 2])
    ax, az = (near[:, 0].max() - near[:, 0].min()) / 2, (near[:, 2].max() - near[:, 2].min()) / 2
    hip_y = body.rig.head["thigh.L"][1]
    low = skin[(skin[:, 1] < waist) & (skin[:, 1] > hip_y - 0.08) & (abs(skin[:, 0]) < 0.30)]
    hx, hz = np.abs(low[:, 0]).max(), max(low[:, 2].max() - mid[1], mid[1] - low[:, 2].min())
    around = 2 * np.pi * (hx + hz) / 2 * turns * (1 + flare)
    cols, rows = int(round(around / step)), int(round((waist - hem) / step))
    v, uv, pin, f = [], [], [], []
    for j in range(rows + 1):
        y = waist + (hem - waist) * j / rows
        d = np.clip((waist - y) / 0.16, 0, 1)
        for i in range(cols + 1):
            u = i / cols
            a = begin + u * turns * 2 * np.pi
            grow = 1 + flare * np.clip((waist - y) / (waist - hem), 0, 1)
            layer = 0.006 + 0.014 * u
            # Small pleats, taken in at the waist and let out below.
            pleat = 0.006 * np.sin(u * turns * 2 * np.pi * 9) * (0.3 + 0.7 * d)
            x = mid[0] + np.sin(a) * ((ax + (hx - ax) * d) * (1 + (grow - 1) * d) + ease * d + layer + pleat)
            z = mid[1] + np.cos(a) * ((az + (hz - az) * d) * (1 + (grow - 1) * d) + ease * d + layer + pleat)
            v.append((x, y, z))
            uv.append((u * around, y))
            pin.append(1.0 if j <= 1 else 0.0)
    for j in range(rows):
        for i in range(cols):
            a = j * (cols + 1) + i
            f.append((a, a + cols + 1, a + cols + 2, a + 1))
    p = Piece(v, f, uv, pin)
    p.fuv = np.array([p.uv[list(q)] for q in p.f])
    return p


def sheet(control, long, wide, step=0.0135, lift=0.0, seed=1):
    """A flat cloth `long` by `wide` metres, laid along a coarse grid of points [along][across]. The points say only where
    it begins; its true size is kept apart as the solver's rest shape."""
    from scipy.interpolate import RectBivariateSpline
    control = np.array(control, float)
    a, b = control.shape[:2]
    na, nb = int(round(long / step)), int(round(wide / step))
    # Points along are spaced by how far they lie from each other.
    gaps = np.linalg.norm(np.diff(control[:, b // 2], axis=0), axis=1)
    ta = np.concatenate([[0], np.cumsum(gaps)]) / gaps.sum()
    tb = np.linspace(0, 1, b)
    u, w = np.linspace(0, 1, na + 1), np.linspace(0, 1, nb + 1)
    v = np.stack([RectBivariateSpline(ta, tb, control[:, :, i], kx=min(3, a - 1), ky=min(3, b - 1))(u, w) for i in range(3)], 2)
    rng = np.random.default_rng(seed)
    # What is gathered lies in folds from the beginning.
    along = np.gradient(v, axis=0)
    across = np.gradient(v, axis=1)
    n = np.cross(along, across)
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    have = np.linalg.norm(np.diff(v, axis=1), axis=2).sum(1)
    short = np.clip(wide / np.maximum(have, 1e-3) - 1, 0, 4)
    folds = 5.5
    phase = rng.uniform(0, 6)
    wave = np.sin(2 * np.pi * folds * w[None] + phase + 0.6 * np.sin(9 * u[:, None]))
    # The height of a wave whose length makes up for what is missing.
    height = have[:, None] / (2 * np.pi * folds) * np.sqrt(np.maximum((1 + short[:, None]) ** 2 - 1, 0) * 2) * 0.55
    v = v + n * (wave * np.minimum(height, 0.035) + lift)[..., None]
    uv = np.stack(np.meshgrid(u * long, w * wide, indexing="ij"), 2).reshape(-1, 2)
    i, j = np.meshgrid(np.arange(na), np.arange(nb), indexing="ij")
    q = (i * (nb + 1) + j).ravel()
    f = np.stack([q, q + nb + 1, q + nb + 2, q + 1], 1)
    p = Piece(v.reshape(-1, 3), f, uv)
    p.fuv = p.uv[p.f]
    p.size = (na + 1, nb + 1)
    return p


def around(piece, body_v, faces=None, room=0.012, rounds=40, hold=None):
    """Eases a garment outward until the whole body lies inside it, before the solver sees it."""
    faces = SKIN if faces is None else faces
    n = normals(body_v, faces)
    used = np.unique(faces)
    tree = cKDTree(body_v[used])
    edges = np.unique(np.sort(np.concatenate([piece.f[:, [i, (i + 1) % 4]] for i in range(4)]), axis=1), axis=0)
    edges = edges[edges[:, 0] != edges[:, 1]]
    count = np.bincount(edges.ravel(), minlength=len(piece.v))[:, None]
    v = piece.v.copy()
    all_edges = np.sort(np.concatenate([piece.f[:, [i, (i + 1) % 4]] for i in range(4)]), axis=1)
    all_edges = all_edges[all_edges[:, 0] != all_edges[:, 1]]
    single, times = np.unique(all_edges, axis=0, return_counts=True)
    soft = np.ones(len(v))
    soft[np.unique(single[times == 1])] = 0
    touched = np.zeros(len(v))
    for r in range(rounds):
        if r < rounds - 6:
            total = np.zeros_like(v)
            np.add.at(total, edges[:, 0], v[edges[:, 1]])
            np.add.at(total, edges[:, 1], v[edges[:, 0]])
            ease = (0.35 * soft * np.clip(touched, 0, 1))[:, None]
            v = v * (1 - ease) + total / count * ease
        d, at = tree.query(v, k=6)
        q, m = body_v[used][at], n[used][at]
        depth = ((v[:, None] - q) * m).sum(2)
        w = 1 / np.maximum(d, 1e-4) ** 2
        w /= w.sum(1, keepdims=True)
        signed = (depth * w).sum(1)
        way = (m * w[..., None]).sum(1)
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
        push = np.where((d[:, 0] < 0.07), np.clip(room - signed, 0, 0.03), 0)
        v += way * push[:, None]
        touched = np.maximum(touched * 0.9, push / 0.004)
    piece.v = v
    return piece


def fall(piece, frames, settle=45, dress=4, beat=6, stiff=30.0, bend=0.06, mass=0.30, gap=0.0045, quality=7, self_hit=True, extra=None,
         follow=None, thin=0.004, shrink=0.0, damping=1.2, friction=2.5, wind=None, faces=None, quiet=True, moving=None, samples=None):
    """Runs the solver. `frames`: the body moving. `extra`: other clothes already on it (vertices, quads).
    `follow`: (indices, positions per frame) of vertices that are held and carried along."""
    scene = bpy.context.scene
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    faces = SKIN if faces is None else faces
    used = np.unique(faces)
    new = -np.ones(faces.max() + 1, int)
    new[used] = np.arange(len(used))
    poses = [frames[0] - normals(frames[0], faces) * thin] + list(frames)
    man = see.mesh("man", poses[0][used], new[faces])
    at = [1] + [1 + dress + beat * i for i in range(len(frames))]
    man.shape_key_add(name="Basis")
    for i, v in enumerate(poses):
        key = man.shape_key_add(name="p%d" % i)
        key.data.foreach_set("co", see.z_up(v[used]).ravel())
        for j, t in ((i - 1, 0.0), (i, 1.0), (i + 1, 0.0)):
            if 0 <= j < len(poses):
                key.value = t
                key.keyframe_insert("value", frame=at[j])
    for layer in man.data.shape_keys.animation_data.action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for curve in bag.fcurves:
                    for k in curve.keyframe_points:
                        k.interpolation = "LINEAR"
    hits = [man]
    if extra is not None:
        hits.append(see.mesh("under", extra[0], extra[1]))
    if moving is not None:
        cover = see.mesh("cover", moving[0][0], moving[1])
        cover.shape_key_add(name="Basis")
        for i, v in enumerate(moving[0]):
            key = cover.shape_key_add(name="m%d" % i)
            key.data.foreach_set("co", see.z_up(v).ravel())
            for j, t in ((i - 1, 0.0), (i, 1.0), (i + 1, 0.0)):
                if 0 <= j < len(moving[0]):
                    key.value = t
                    key.keyframe_insert("value", frame=at[j])
        hits.append(cover)
    for ob in hits:
        ob.modifiers.new("hit", "COLLISION")
        ob.collision.thickness_outer = gap
        ob.collision.thickness_inner = 0.02
        ob.collision.cloth_friction = friction
        ob.collision.use_culling = False
    cloth = see.mesh("cloth", piece.v, piece.f)
    group = cloth.vertex_groups.new(name="pin")
    for i in np.nonzero(piece.pin > 0)[0]:
        group.add([int(i)], float(piece.pin[i]), "REPLACE")
    if follow is not None:
        cloth.shape_key_add(name="Basis")
        for i, v in enumerate(follow):
            key = cloth.shape_key_add(name="q%d" % i)
            key.data.foreach_set("co", see.z_up(v).ravel())
            for j, t in ((i - 1, 0.0), (i, 1.0), (i + 1, 0.0)):
                if 0 <= j < len(follow):
                    key.value = t
                    key.keyframe_insert("value", frame=at[j])
    m = cloth.modifiers.new("cloth", "CLOTH")
    c = m.settings
    if getattr(piece, "rest", None) is not None:
        if cloth.data.shape_keys is None:
            cloth.shape_key_add(name="Basis")
        flat = cloth.shape_key_add(name="flat")
        flat.data.foreach_set("co", see.z_up(piece.rest).ravel())
        flat.value = 0
        c.rest_shape_key = flat
    c.quality, c.mass = quality, mass
    c.tension_stiffness = c.compression_stiffness = stiff
    c.shear_stiffness, c.bending_stiffness = stiff * 0.25, bend
    c.tension_damping = c.compression_damping = 6
    c.shear_damping, c.bending_damping = 4, 0.4
    c.air_damping = damping
    c.shrink_min = shrink
    if piece.pin.any():
        c.vertex_group_mass = "pin"
        c.pin_stiffness = 1.0
    m.collision_settings.collision_quality = 3
    m.collision_settings.distance_min = gap
    m.collision_settings.use_self_collision = self_hit
    m.collision_settings.self_distance_min = 0.0035
    m.collision_settings.self_friction = 4
    last = at[-1] + settle
    m.point_cache.frame_start, m.point_cache.frame_end = 1, last
    scene.frame_start, scene.frame_end = 1, last
    for t in range(1, last + 1):
        scene.frame_set(t)
        if samples is not None and t in at:
            done = cloth.evaluated_get(bpy.context.evaluated_depsgraph_get())
            now = np.empty(len(piece.v) * 3)
            done.data.vertices.foreach_get("co", now)
            samples.append(see.y_up(now.reshape(-1, 3)))
    deps = bpy.context.evaluated_depsgraph_get()
    done = cloth.evaluated_get(deps)
    out = np.empty(len(piece.v) * 3)
    done.data.vertices.foreach_get("co", out)
    return see.y_up(out.reshape(-1, 3))
