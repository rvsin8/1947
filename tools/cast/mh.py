"""Reads MakeHuman's CC0 base mesh, shape targets and rig, and nothing else.

Source: https://github.com/makehumancommunity/makehuman, commit
a8bc2d54ff0ac92e78ff71431b1023eda42bf482, folder makehuman/data. CC0 1.0 (LICENSE.ASSETS.md).
Every file that is opened is remembered with its SHA-256, for docs/cast/PROVENANCE.md.

MakeHuman works in decimetres, Y up, facing +Z, which is also how this game looks at a person.
"""
import hashlib
import json
import os
from pathlib import Path

import numpy as np

DATA = Path(os.environ.get("MH_DATA", "/home/claude/tools/mh/makehuman/data"))
OPENED = {}
_cache = {}


def _read(path):
    raw = (DATA / path).read_bytes()
    OPENED[str(path)] = hashlib.sha256(raw).hexdigest()
    return raw.decode("utf-8", "replace")


class Base:
    def __init__(self):
        verts, uvs, faces, fuv, groups = [], [], [], [], []
        names, current = {}, None
        for line in _read("3dobjs/base.obj").splitlines():
            bit = line.split()
            if not bit:
                continue
            if bit[0] == "v":
                verts.append([float(x) for x in bit[1:4]])
            elif bit[0] == "vt":
                uvs.append([float(x) for x in bit[1:3]])
            elif bit[0] == "g":
                current = names.setdefault(bit[1], len(names))
            elif bit[0] == "f":
                corner = [c.split("/") for c in bit[1:]]
                if len(corner) == 3:
                    corner.append(corner[2])
                faces.append([int(c[0]) - 1 for c in corner[:4]])
                fuv.append([int(c[1]) - 1 for c in corner[:4]])
                groups.append(current)
        self.v = np.array(verts)
        self.uv = np.array(uvs)
        self.f = np.array(faces)
        self.fuv = np.array(fuv)
        self.group = np.array(groups)
        self.names = names

    def faces(self, *names):
        return np.isin(self.group, [self.names[n] for n in names])

    def verts(self, *names):
        return np.unique(self.f[self.faces(*names)])


def target(name):
    if name not in _cache:
        rows = [l.split() for l in _read("targets/%s.target" % name).splitlines() if l and l[0] != "#"]
        index = np.array([int(r[0]) for r in rows], int)
        way = np.array([[float(x) for x in r[1:4]] for r in rows], float).reshape(-1, 3)
        _cache[name] = (index, way)
    return _cache[name]


def has(name):
    return (DATA / ("targets/%s.target" % name)).exists()


def add(v, name, amount):
    if abs(amount) > 1e-6:
        index, way = target(name)
        v[index] += way * amount


def _between(value, stops):
    """Weights of the two neighbours of `value` on a line of named stops."""
    for (a, na), (b, nb) in zip(stops, stops[1:]):
        if value <= b:
            u = min(max((value - a) / (b - a), 0.0), 1.0)
            return {na: 1.0 - u, nb: u}
    return {stops[-1][1]: 1.0}


def shape(base, p):
    """The body of one person. Years, build and descent first, then what is this person's alone."""
    v = base.v.copy()
    years = _between(p["age"], [(1, "baby"), (12, "child"), (25, "young"), (90, "old")])
    sex = {"male": p["male"], "female": 1.0 - p["male"]}
    muscle = _between(p.get("muscle", 0.5), [(0, "minmuscle"), (0.5, "averagemuscle"), (1, "maxmuscle")])
    weight = _between(p.get("weight", 0.5), [(0, "minweight"), (0.5, "averageweight"), (1, "maxweight")])
    tall = _between(p.get("height", 0.5), [(0, "minheight"), (0.5, ""), (1, "maxheight")])
    ideal = _between(p.get("proportions", 0.5), [(0, "uncommonproportions"), (0.5, ""), (1, "idealproportions")])
    for s, ws in sex.items():
        for y, wy in years.items():
            for d, wd in p["descent"].items():
                add(v, "macrodetails/%s-%s-%s" % (d, s, y), ws * wy * wd)
            for m, wm in muscle.items():
                for k, wk in weight.items():
                    w = ws * wy * wm * wk
                    if w < 1e-6:
                        continue
                    add(v, "macrodetails/universal-%s-%s-%s-%s" % (s, y, m, k), w)
                    for h, wh in tall.items():
                        if h and wh:
                            add(v, "macrodetails/height/%s-%s-%s-%s-%s" % (s, y, m, k, h), w * wh)
                    for i, wi in ideal.items():
                        if i and wi:
                            add(v, "macrodetails/proportions/%s-%s-%s-%s-%s" % (s, y, m, k, i), w * wi)
    for name, amount in p.get("detail", {}).items():
        # "eyes/*-eye-scale" stands for both sides, "nose/nose-width1" for its two directions.
        for side in ("l", "r") if "*" in name else ("",):
            one = name.replace("*", side)
            if has(one):
                add(v, one, amount)
                continue
            for up, down in (("-incr", "-decr"), ("-up", "-down"), ("-out", "-in"), ("-forward", "-backward"),
                             ("-convex", "-concave"), ("-uncompress", "-compress")):
                if has(one + up) and has(one + down):
                    add(v, one + (up if amount > 0 else down), abs(amount))
                    break
            else:
                raise KeyError("No such shape: " + one)
    return v


def graft(base, own, body, weights):
    """`own` above the neck, `body` below it, so that clothes cut for one fit another. The two rings meet at the collar."""
    y = body[:, 1]
    lo, hi = weights
    m = np.clip((y - lo) / (hi - lo), 0, 1)
    m = m * m * (3 - 2 * m)
    # Arms and hands hang below, so height alone tells the head from the rest.
    ring = np.unique(base.f[base.faces("body")])
    ring = ring[(y[ring] > lo) & (y[ring] < hi) & (np.abs(body[ring, 0]) < 0.9)]
    shift = (body[ring] - own[ring]).mean(0)
    return body * (1 - m[:, None]) + (own + shift) * m[:, None]


def rig():
    return json.loads(_read("rigs/default.mhskel")), json.loads(_read("rigs/default_weights.mhw"))["weights"]
