"""Puts each person's clothes on and keeps what comes out. python3 wardrobe.py KEEP who ...

July and August in Lahore: everything here is cotton, and the old man's shawl too. Nobody's faith is to be read from
what they wear (data/language_review.md), so cut, colour and the way a turban is tied give no hint of it.
"""
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bpy
import numpy as np

import body as B
import tailor as T
from body import BASE


def together(*parts):
    v, f, n = [], [], 0
    for a, b in parts:
        v.append(a)
        f.append(np.asarray(b) + n)
        n += len(a)
    return np.concatenate(v), np.concatenate(f)


def marks(b):
    """Places on a body that cloth is laid by."""
    skin = b.v[np.unique(T.SKIN)]
    eyes = np.concatenate(b.eyes()).mean(0)
    head = skin[skin[:, 1] > eyes[1] - 0.02]
    return {"eyes": eyes, "crown": head[head[:, 1].argmax()], "back": head[:, 2].min(), "wide": head[abs(head[:, 1] - eyes[1] - 0.03) < 0.02][:, 0].max(),
            "neck": b.heads["neck"], "sl": b.heads["upperarm.L"], "sr": b.heads["upperarm.R"], "hip": b.heads["thigh.L"], "knee": b.heads["shin.L"]}


def dupatta(b, m, long=2.20, wide=0.80, step=0.0150):
    """Over the hair; the left side falls behind the shoulder, the right side crosses the breast and is thrown over it."""
    k = b.v[:, 1].max() / 1.567
    e, c = m["eyes"], m["crown"]
    top, zf, zb = c[1] + 0.030, e[2] - 0.045, m["back"] - 0.03
    sy, sx, sz = m["sl"][1] + 0.055, m["sl"][0], m["sl"][2]
    w = m["wide"] + 0.030
    y = lambda d: sy + d * k
    grid = [
        [(sx * 0.60, y(-0.52), zb - 0.045), (sx * 0.95, y(-0.52), zb - 0.045), (sx * 1.30, y(-0.50), zb - 0.02)],
        [(sx * 0.60, y(-0.26), zb - 0.045), (sx * 0.95, y(-0.26), zb - 0.045), (sx * 1.30, y(-0.25), zb)],
        [(sx * 0.60, y(0.035), sz + 0.05), (sx * 0.75, y(0.02), sz - 0.03), (sx * 1.0, y(-0.10), zb - 0.02)],
        [(w * 0.98, e[1] - 0.045 * k, zf - 0.030), (w * 1.02, e[1] - 0.06 * k, (zf + zb) / 2 - 0.02), (w * 1.15, y(-0.03), zb - 0.03)],
        [(w * 0.72, top - 0.030 * k, zf), (w * 0.80, top - 0.05 * k, (zf + zb) / 2 - 0.03), (w * 0.70, y(-0.05), zb - 0.05)],
        [(0, top, zf + 0.004), (0, top - 0.02, (zf + zb) / 2 - 0.05), (0, y(-0.06), zb - 0.06)],
        [(-w * 0.72, top - 0.030 * k, zf), (-w * 0.80, top - 0.05 * k, (zf + zb) / 2 - 0.03), (-w * 0.70, y(-0.05), zb - 0.05)],
        [(-w * 0.98, e[1] - 0.045 * k, zf - 0.030), (-w * 1.02, e[1] - 0.06 * k, (zf + zb) / 2 - 0.02), (-w * 1.15, y(-0.03), zb - 0.03)],
        [(-sx * 0.50, y(0.030), sz + 0.085), (-sx * 0.95, y(0.005), sz + 0.03), (-sx * 1.35, y(-0.10), sz - 0.03)],
        [(-0.02, y(-0.075), sz + 0.165), (-sx * 0.25, y(-0.15), sz + 0.185), (-sx * 0.60, y(-0.25), sz + 0.18)],
        [(sx * 0.62, y(0.055), sz + 0.075), (sx * 0.80, y(0.040), sz + 0.085), (sx * 1.0, y(0.015), sz + 0.085)],
        [(sx * 0.10, y(-0.06), zb - 0.080), (sx * 0.36, y(-0.06), zb - 0.090), (sx * 0.62, y(-0.07), zb - 0.080)],
        [(-sx * 0.10, y(-0.36), zb - 0.100), (sx * 0.16, y(-0.36), zb - 0.105), (sx * 0.42, y(-0.36), zb - 0.095)],
    ]
    p = T.sheet(grid, long, wide, step)
    na, nb = p.size
    s = np.repeat(np.linspace(0, 1, na), nb)
    t = np.tile(np.linspace(0, 1, nb), na)
    over = np.exp(-((p.v[:, 0]) / 0.045) ** 2) * (t < 0.10) * (p.v[:, 1] > top - 0.05)
    p.pin = np.where(over > 0.5, 1.0, 0.0)
    return p


def shawl(b, m, long=2.2, wide=0.90, step=0.0155):
    """A light cotton chadar across the back and over both shoulders, one end lower than the other."""
    k = b.v[:, 1].max() / 1.609
    sy, sx, sz = m["sl"][1] + 0.060, m["sl"][0], m["sl"][2]
    zb = b.v[np.unique(T.SKIN)][:, 2].min()
    back = sz - 0.15
    y = lambda d: sy + d * k
    grid = [
        [(sx * 0.35, y(-0.70), sz + 0.22), (sx * 0.85, y(-0.70), sz + 0.22), (sx * 1.40, y(-0.68), sz + 0.15)],
        [(sx * 0.40, y(-0.32), sz + 0.20), (sx * 0.90, y(-0.32), sz + 0.20), (sx * 1.55, y(-0.30), sz + 0.10)],
        [(sx * 0.52, y(0.030), sz + 0.09), (sx * 0.95, y(0.005), sz + 0.06), (sx * 1.65, y(-0.18), sz + 0.00)],
        [(sx * 0.42, y(0.055), sz - 0.03), (sx * 0.95, y(-0.02), back + 0.03), (sx * 1.35, y(-0.30), back + 0.00)],
        [(0, y(0.045), back + 0.055), (0, y(-0.15), back - 0.02), (0, y(-0.52), back - 0.01)],
        [(-sx * 0.42, y(0.055), sz - 0.03), (-sx * 0.95, y(-0.02), back + 0.03), (-sx * 1.35, y(-0.30), back + 0.00)],
        [(-sx * 0.52, y(0.030), sz + 0.09), (-sx * 0.95, y(0.005), sz + 0.06), (-sx * 1.65, y(-0.18), sz + 0.00)],
        [(-sx * 0.40, y(-0.32), sz + 0.20), (-sx * 0.90, y(-0.32), sz + 0.20), (-sx * 1.55, y(-0.30), sz + 0.10)],
        [(-sx * 0.35, y(-0.55), sz + 0.22), (-sx * 0.85, y(-0.55), sz + 0.22), (-sx * 1.40, y(-0.54), sz + 0.15)],
    ]
    return T.sheet(grid, long, wide, step)


def lap_shawl(b, m, long=2.0, wide=0.86, step=0.0155):
    """The same chadar on somebody sitting: its ends come to rest on the thighs."""
    k = b.scale / 1.0
    sy, sx, sz = m["sl"][1] + 0.060, m["sl"][0], m["sl"][2]
    back = sz - 0.15
    lap = m["hip"][1] + 0.135
    y = lambda d: sy + d * k
    side = lambda s, end: [
        [(s * sx * 0.62, lap + 0.02, sz + end), (s * sx * 1.05, lap + 0.03, sz + end - 0.02), (s * sx * 1.55, lap + 0.03, sz + end - 0.10)],
        [(s * sx * 0.60, lap + 0.10, sz + 0.20), (s * sx * 1.05, lap + 0.10, sz + 0.20), (s * sx * 1.65, lap + 0.10, sz + 0.10)],
        [(s * sx * 0.52, y(0.030), sz + 0.09), (s * sx * 0.95, y(0.005), sz + 0.06), (s * sx * 1.65, y(-0.18), sz + 0.00)],
        [(s * sx * 0.42, y(0.055), sz - 0.03), (s * sx * 0.95, y(-0.02), back + 0.03), (s * sx * 1.35, y(-0.30), back + 0.00)],
    ]
    grid = side(1, 0.34) + [[(0, y(0.045), back + 0.055), (0, y(-0.15), back - 0.02), (0, y(-0.50), back - 0.01)]] + side(-1, 0.28)[::-1]
    return T.sheet(grid, long, wide, step)


WEARS = {
    "mother": {"legs": dict(wide=0.112, ankle=0.055), "tunic": dict(over_knee=0.015, ease=0.060, flare=0.10, sleeve=0.93, cuff=0.054, upper=0.092, slit=0.26, neck=(0.066, 0.075, 0.018))},
    "father": {"wrap": dict(turns=1.45, flare=0.16), "tunic": dict(over_knee=0.115, ease=0.085, flare=0.10, sleeve=1.02, cuff=0.064, upper=0.108, slit=0.24, neck=(0.055, 0.040, 0.010))},
    "grandfather": {"wrap": dict(turns=1.40, flare=0.14), "tunic": dict(over_knee=0.045, ease=0.10, flare=0.10, sleeve=1.02, cuff=0.068, upper=0.112, slit=0.24, neck=(0.055, 0.040, 0.010))},
    "sister": {"legs": dict(wide=0.092, ankle=0.042, step=0.0105), "tunic": dict(over_knee=0.005, ease=0.062, flare=0.23, sleeve=0.86, cuff=0.046, upper=0.074, slit=0.0, neck=(0.052, 0.036, 0.012), step=0.0098)},
    "neighbour": {"legs": dict(wide=0.120, ankle=0.058), "tunic": dict(over_knee=-0.03, ease=0.085, flare=0.16, sleeve=1.0, cuff=0.060, upper=0.100, slit=0.26, neck=(0.066, 0.060, 0.018))},
    "reader": {"legs": dict(wide=0.094, ankle=0.090), "tunic": dict(over_knee=0.02, ease=0.080, flare=0.08, sleeve=1.02, cuff=0.060, upper=0.104, slit=0.30, neck=(0.054, 0.040, 0.010))},
}
WEARS.update({
    "keeper": {"wrap": dict(turns=1.40, flare=0.12), "tunic": dict(over_knee=0.02, ease=0.105, flare=0.12, sleeve=1.02, cuff=0.070, upper=0.120, slit=0.24, neck=(0.058, 0.042, 0.010))},
    "carter": {"wrap": dict(turns=1.45, flare=0.16), "tunic": dict(over_knee=0.10, ease=0.085, flare=0.10, sleeve=0.90, cuff=0.066, upper=0.108, slit=0.24, neck=(0.055, 0.040, 0.010))},
    "lampman": {"legs": dict(wide=0.090, ankle=0.074), "tunic": dict(over_knee=0.10, ease=0.075, flare=0.08, sleeve=0.98, cuff=0.058, upper=0.098, slit=0.28, neck=(0.052, 0.040, 0.010))},
    "noor": {"legs": dict(wide=0.088, ankle=0.044, step=0.0105), "tunic": dict(over_knee=0.02, ease=0.060, flare=0.22, sleeve=0.90, cuff=0.044, upper=0.070, slit=0.0, neck=(0.050, 0.036, 0.012), step=0.0098)},
})
OVER = {"mother": dupatta, "neighbour": dupatta, "grandfather": shawl}


def drape(name, keep):
    """Only the outermost cloth, over what was put on before."""
    t0 = time.time()
    who = name.removesuffix("_sat")
    b = B.Body(who, name)
    old = dict(np.load(Path(keep) / (name + ".npz")))
    shirt = old["tunic_v"], old["tunic_f"]
    if b.seated:
        shirt = together(shirt, (old["wrap_v"], old["wrap_f"]), T.seat(b))
        p = lap_shawl(b, marks(b))
    else:
        p = OVER[who](b, marks(b))
    cv, cf = together((b.v, T.SKIN), shirt)
    T.around(p, cv, cf, room=0.014, rounds=20)
    old["over_start"] = p.v
    v = T.fall(p, [b.v], settle=60, extra=shirt, thin=0.0, bend=0.05, stiff=22.0, mass=0.25, friction=14.0, quality=5)
    old["over_v"], old["over_f"], old["over_uv"], old["over_part"] = v, p.f, p.fuv, p.part
    np.savez(Path(keep) / (name + ".npz"), **old)
    print(name, "shawl", round(time.time() - t0), flush=True)


def dress_seated(stance, keep):
    """Dressed standing, then sat down, each layer going along with the one below."""
    t0 = time.time()
    name = stance.removesuffix("_sat")
    b = B.Body(name, stance)
    up = b.standing
    frames = T.sit_down(b)
    lift = frames[0] - T.movement(up, 6)[0]
    m = marks(up)
    wears = WEARS[name]
    rest = T.seat(b)
    ready = T.movement(up, 6)[0]
    under_moves = []
    if "legs" in wears:
        p = T.legs(up, ready, m["hip"][1] + 0.05, up.heads["foot.L"][1] - 0.012, **wears["legs"])
        T.around(p, ready, room=0.010, rounds=16)
    else:
        p = T.wrap(up, ready, m["hip"][1] + 0.135, 0.105 * m["knee"][1] / 0.45, **wears["wrap"])
        T.around(p, ready, room=0.008, rounds=10)
    p.v = p.v + lift[0]
    # What is tied at the waist goes where the hips go.
    held = []
    pin = np.nonzero(p.pin > 0)[0]
    skin = np.unique(T.SKIN)
    from scipy.spatial import cKDTree
    near = cKDTree(frames[0][skin]).query(p.v[pin], k=6)[1]
    for f in frames:
        v = p.v.copy()
        for n, i in enumerate(pin):
            a, c = frames[0][skin][near[n]], f[skin][near[n]]
            ma, mc = a.mean(0), c.mean(0)
            u, _, vt = np.linalg.svd((a - ma).T @ (c - mc))
            d = np.sign(np.linalg.det(vt.T @ u.T))
            r = vt.T @ np.diag([1, 1, d]) @ u.T
            v[i] = r @ (p.v[i] - ma) + mc
        held.append(v)
    v = T.fall(p, frames, settle=30, bend=0.05, thin=0.0, extra=rest, samples=under_moves, follow=[held[0]] + held)
    out = {("legs" if "legs" in wears else "wrap"): (p, v)}
    moving = [under_moves[0]] + under_moves[1:], p.f
    print(stance, "below", round(time.time() - t0), flush=True)
    spec = dict(wears["tunic"])
    spec.setdefault("step", 0.0115)
    q = T.tunic(up, ready, m["knee"][1] + spec.pop("over_knee"), **spec)
    T.around(q, ready)
    q.v = q.v + lift[0]
    cv, cf = together((frames[0], T.SKIN), (under_moves[0], p.f))
    T.around(q, cv, cf, room=0.012, rounds=14)
    v = T.fall(q, frames, settle=34, extra=rest, moving=moving, faces=T.no_hands(b))
    out["tunic"] = q, v
    print(stance, "shirt", round(time.time() - t0), flush=True)
    flat = {"body": b.v}
    for k, x in out.items():
        flat[k + "_v"], flat[k + "_f"], flat[k + "_uv"], flat[k + "_part"], flat[k + "_start"] = x[1], x[0].f, x[0].fuv, x[0].part, x[0].v
    np.savez(Path(keep) / (stance + ".npz"), **flat)
    if name in OVER:
        drape(stance, keep)


def dress(name, keep):
    if name.endswith("_sat"):
        return dress_seated(name, keep)
    t0 = time.time()
    b = B.Body(name)
    frames = T.movement(b)
    m = marks(b)
    wears = WEARS[name]
    out = {"body": b.v}
    under = None
    if "legs" in wears:
        spec = dict(wears["legs"])
        p = T.legs(b, frames[0], m["hip"][1] + 0.05, b.heads["foot.L"][1] - 0.012, **spec)
        T.around(p, frames[0], room=0.010, rounds=16)
        v = T.fall(p, [frames[0]], settle=34, bend=0.05, thin=0.0)
        out["legs"] = p, v
        # The shirt only has to clear what shows below it.
        under = v, p.f[v[p.f][:, :, 1].max(1) < m["knee"][1] + 0.16 * b.scale]
    else:
        p = T.wrap(b, frames[0], m["hip"][1] + 0.135, 0.105 * m["knee"][1] / 0.45, **wears["wrap"])
        T.around(p, frames[0], room=0.008, rounds=10)
        v = T.fall(p, [frames[0]], settle=40, bend=0.05, thin=0.0)
        out["wrap"] = p, v
        under = v, p.f
    print(name, "below", round(time.time() - t0), flush=True)
    spec = dict(wears["tunic"])
    spec.setdefault("step", 0.0115)
    p = T.tunic(b, frames[0], m["knee"][1] + spec.pop("over_knee"), **spec)
    T.around(p, frames[0])
    v, f = together((frames[0], T.SKIN), under)
    T.around(p, v, f, room=0.012, rounds=14)
    v = T.fall(p, frames, settle=30, extra=under, faces=T.no_hands(b))
    out["tunic"] = p, v
    print(name, "shirt", round(time.time() - t0), flush=True)
    flat = {"body": b.v}
    for k, x in out.items():
        if k != "body":
            flat[k + "_v"], flat[k + "_f"], flat[k + "_uv"], flat[k + "_part"], flat[k + "_start"] = x[1], x[0].f, x[0].fuv, x[0].part, x[0].v
    np.savez(Path(keep) / (name + ".npz"), **flat)
    if name in OVER:
        drape(name, keep)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    Path(sys.argv[1]).mkdir(parents=True, exist_ok=True)
    for who in sys.argv[2:]:
        if who.startswith("over:"):
            drape(who[5:], sys.argv[1])
        else:
            dress(who, sys.argv[1])
