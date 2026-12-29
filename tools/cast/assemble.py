"""Brings a person together: skin, cloth, hair and bones, and writes the figure for the game and its Blender source.

python3 assemble.py WEAR PICTURES OUT who ...   (WEAR from wardrobe.py, PICTURES from skin.py, fabric.py and head.py)
"""
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from scipy.spatial import cKDTree

import body as B
import head as H
import mh
import rig as R
import skin as S
from body import BASE, normals
from fabric import REPEAT
from people import FITS, kind as kind_of
from head import Part, join
import moves

SKIN = BASE.f[BASE.faces("body")]
TURN = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)  # the game's axes to Blender's

# What everything is made of. tint: sRGB, multiplied with the picture.
CLOTH = {
    "mother": {"tunic": ("sprig", (1, 1, 1)), "legs": ("khaddar", (0.60, 0.585, 0.56)), "over": ("mulmul", (0.93, 0.87, 0.74)), "border": (0.52, 0.13, 0.09)},
    "father": {"tunic": ("khaddar", (0.86, 0.83, 0.75)), "wrap": ("check", (1, 1, 1)), "turban": ("mulmul", (0.80, 0.74, 0.61))},
    "grandfather": {"tunic": ("khaddar", (0.83, 0.79, 0.70)), "wrap": ("khaddar", (0.70, 0.655, 0.56)), "over": ("khaddar", (0.66, 0.55, 0.42)), "border": (0.36, 0.22, 0.17), "turban": ("mulmul", (0.83, 0.80, 0.72))},
    "sister": {"tunic": ("dots", (1, 1, 1)), "legs": ("khaddar", (0.63, 0.635, 0.62)), "ribbon": (0.60, 0.16, 0.13)},
    "neighbour": {"tunic": ("khaddar", (0.42, 0.46, 0.52)), "legs": ("khaddar", (0.72, 0.70, 0.64)), "over": ("mulmul", (0.62, 0.66, 0.44)), "border": (0.13, 0.30, 0.22)},
    "reader": {"tunic": ("stripe", (1, 1, 1)), "legs": ("khaddar", (0.84, 0.82, 0.76)), "turban": ("mulmul", (0.58, 0.60, 0.60))},
    "keeper": {"tunic": ("khaddar", (0.88, 0.86, 0.80)), "wrap": ("khaddar", (0.76, 0.71, 0.62)), "turban": ("mulmul", (0.80, 0.60, 0.34))},
    "baldev": {"tunic": ("rib", (0.60, 0.52, 0.40)), "wrap": ("khaddar", (0.42, 0.44, 0.46)), "turban": ("mulmul", (0.42, 0.24, 0.20))},
    "carter": {"tunic": ("khaddar", (0.62, 0.56, 0.45)), "wrap": ("khaddar", (0.38, 0.33, 0.28)), "turban": ("mulmul", (0.66, 0.36, 0.26))},
    "lampman": {"tunic": ("khaddar", (0.42, 0.40, 0.36)), "legs": ("khaddar", (0.62, 0.58, 0.50))},
    "runner": {"tunic": ("rib", (0.94, 0.93, 0.90)), "legs": ("khaddar", (0.56, 0.52, 0.46))},
    "dyer": {"tunic": ("khaddar", (0.36, 0.40, 0.46)), "legs": ("khaddar", (0.62, 0.62, 0.60)), "turban": ("mulmul", (0.74, 0.72, 0.66))},
    "sakina": {"tunic": ("bud", (1, 1, 1)), "legs": ("khaddar", (0.70, 0.68, 0.62)), "over": ("mulmul", (0.80, 0.66, 0.46)), "border": (0.18, 0.22, 0.36)},
    "shanti": {"tunic": ("vine", (1, 1, 1)), "legs": ("khaddar", (0.46, 0.28, 0.24)), "over": ("mulmul", (0.62, 0.34, 0.28)), "border": (0.70, 0.52, 0.26)},
    "bimla": {"tunic": ("khaddar", (0.58, 0.50, 0.40)), "legs": ("khaddar", (0.72, 0.70, 0.64)), "over": ("mulmul", (0.42, 0.52, 0.46)), "border": (0.44, 0.17, 0.12)},
    "naseem": {"tunic": ("rib", (0.46, 0.40, 0.50)), "legs": ("khaddar", (0.66, 0.63, 0.57)), "over": ("mulmul", (0.86, 0.84, 0.78)), "border": (0.36, 0.33, 0.30)},
    "leela": {"tunic": ("khaddar", (0.70, 0.55, 0.30)), "legs": ("khaddar", (0.74, 0.72, 0.66)), "over": ("mulmul", (0.88, 0.86, 0.80)), "border": (0.58, 0.40, 0.16)},
    "devki": {"tunic": ("khaddar", (0.80, 0.78, 0.72)), "legs": ("khaddar", (0.74, 0.72, 0.66)), "over": ("mulmul", (0.88, 0.87, 0.83)), "border": (0.62, 0.60, 0.56)},
    "masi": {"tunic": ("khaddar", (0.52, 0.27, 0.22)), "legs": ("khaddar", (0.78, 0.75, 0.68)), "over": ("mulmul", (0.84, 0.66, 0.36)), "border": (0.50, 0.16, 0.10)},
    "farida": {"tunic": ("vine", (0.52, 0.64, 0.62)), "legs": ("khaddar", (0.56, 0.60, 0.56)), "over": ("mulmul", (0.80, 0.83, 0.78)), "border": (0.14, 0.32, 0.34)},
    "noor": {"tunic": ("vine", (0.98, 1.0, 0.98)), "legs": ("khaddar", (0.34, 0.44, 0.44)), "ribbon": (0.20, 0.34, 0.40)},
}
HAIR = {"mother": (0.105, 0.078, 0.062), "father": (0.110, 0.082, 0.066), "grandfather": (0.80, 0.775, 0.73), "sister": (0.120, 0.082, 0.060),
        "neighbour": (0.36, 0.34, 0.33), "reader": (0.30, 0.28, 0.27),
        "keeper": (0.150, 0.118, 0.100), "baldev": (0.50, 0.475, 0.450), "carter": (0.70, 0.675, 0.640), "lampman": (0.098, 0.074, 0.062), "runner": (0.100, 0.074, 0.060), "dyer": (0.44, 0.415, 0.395),
        "sakina": (0.112, 0.080, 0.062), "shanti": (0.095, 0.070, 0.058), "bimla": (0.170, 0.138, 0.120), "naseem": (0.40, 0.375, 0.355), "leela": (0.092, 0.068, 0.056), "devki": (0.82, 0.80, 0.775), "masi": (0.130, 0.098, 0.080), "farida": (0.088, 0.064, 0.054), "noor": (0.118, 0.082, 0.062)}
LEATHER = {"mother": (0.40, 0.21, 0.15), "sister": (0.42, 0.20, 0.16), "father": (0.33, 0.19, 0.12), "grandfather": (0.42, 0.27, 0.17), "reader": (0.20, 0.13, 0.10), "neighbour": (0.31, 0.17, 0.12),
           "keeper": (0.42, 0.25, 0.15), "baldev": (0.28, 0.18, 0.13), "carter": (0.36, 0.25, 0.17), "lampman": (0.24, 0.16, 0.12), "runner": (0.30, 0.18, 0.12), "dyer": (0.27, 0.19, 0.16),
           "sakina": (0.44, 0.24, 0.15), "shanti": (0.38, 0.18, 0.13), "bimla": (0.30, 0.20, 0.14), "naseem": (0.33, 0.22, 0.16), "leela": (0.45, 0.29, 0.18), "devki": (0.29, 0.21, 0.17), "masi": (0.41, 0.22, 0.15), "farida": (0.35, 0.22, 0.14), "noor": (0.36, 0.20, 0.13)}
# A moustache: [hairs, length, how far it droops]. A beard: [hairs, longest, shortest].
MOUSTACHE = {"father": (430, 0.80, 0.72), "reader": (400, 0.55, 0.85), "grandfather": (260, 1.55, 0.95), "keeper": (760, 1.40, 0.42), "baldev": (420, 0.95, 1.20), "dyer": (380, 0.50, 1.15), "carter": (460, 1.10, 1.35)}
BEARD = {"grandfather": (1050, 0.098, 0.019), "baldev": (820, 0.030, 0.011)}
# A pagri: [lengths, fullness, how steeply they cross].
PAGRI = {"father": (6, 0.86, 1.0), "grandfather": (6, 1.0, 0.8), "reader": (4, 0.60, 0.7), "keeper": (7, 1.16, 1.25), "baldev": (5, 0.80, 1.45), "dyer": (4, 0.62, 1.2), "carter": (5, 0.92, 1.7)}

UNITS = "expression/units/caucasian/"
FACES = {
    # Restrained on purpose: at full strength each is about as much as a face shows across a courtyard.
    "blink_L": {"eye-left-closure": 1.0}, "blink_R": {"eye-right-closure": 1.0},
    "low": {"eye-left-slit": 0.55, "eye-right-slit": 0.55},
    "wide": {"eye-left-opened-up": 0.55, "eye-right-opened-up": 0.55},
    "worry": {"eyebrows-left-inner-up": 0.75, "eyebrows-right-inner-up": 0.75, "eyebrows-left-down": 0.12, "eyebrows-right-down": 0.12},
    "frown": {"eyebrows-left-down": 0.60, "eyebrows-right-down": 0.60, "nose-compression": 0.10},
    "smile": {"mouth-corner-puller": 0.42, "eye-left-slit": 0.22, "eye-right-slit": 0.22},
    "sorrow": {"mouth-depression": 0.32, "mouth-compression": 0.10},
    "press": {"mouth-compression": 0.42},
    "speak": {"mouth-open": 0.155, "mouth-parling": 0.35},
}


def z(v):
    return np.asarray(v, float) @ TURN.T


def edges_of(f):
    count = {}
    for q in f:
        for a, b in zip(q, q[1:] + q[:1]):
            if a != b:
                count.setdefault((min(a, b), max(a, b)), []).append((a, b))
    return count


def smooth_weights(w, f, rounds, hold=None):
    e = np.array(list(edges_of(f)))
    n = np.bincount(e.ravel(), minlength=len(w)).astype(float)[:, None]
    for _ in range(rounds):
        total = np.zeros_like(w)
        np.add.at(total, e[:, 0], w[e[:, 1]])
        np.add.at(total, e[:, 1], w[e[:, 0]])
        new = w * 0.4 + 0.6 * total / np.maximum(n, 1)
        w = new if hold is None else np.where(hold[:, None], w, new)
    return w


class Person:
    def __init__(self, stance, wear):
        self.name = name = stance.removesuffix("_sat")
        # Whose cut and habits: "father" for every man in a shirt over a tehmat, and so on.
        self.kind = kind_of(name)
        self.stance, self.seated = stance, stance.endswith("_sat")
        self.b = B.Body(name, stance)
        self.rig = self.b.rig
        self.h = H.Head(self.b)
        self.wear = dict(np.load(Path(wear) / (FITS.get(name, name) + stance.removeprefix(name) + ".npz")))
        self.bones = list(R.ORDER)
        self.at = {n: (self.b.heads[n], self.b.tails[n], R.PARENT[n]) for n in R.ORDER}
        self.parts = []
        self.w = {}
        up = self.b.world["head"]
        self.up = lambda v: np.asarray(v) @ up[:3, :3].T + up[:3, 3]
        self.turned = up[:3, :3]
        self.skin_tree = cKDTree(self.b.v[:13380])

    def bone(self, name, head, tail, parent):
        self.bones.append(name)
        self.at[name] = (np.array(head, float), np.array(tail, float), parent)

    def column(self, name):
        return self.bones.index(name)

    def rigid(self, count, bone):
        w = np.zeros((count, 96))
        w[:, self.column(bone)] = 1
        return w

    def add(self, part, w, kind="rest"):
        """w: weights per vertex, columns as self.bones (padded)."""
        part.kind = kind
        part.w = w
        self.parts.append(part)

    def padded(self, w):
        out = np.zeros((len(w), 96))
        out[:, : w.shape[1]] = w
        return out

    # ------------------------------------------------------------------ skin

    def under_cloth(self, margin=0.016):
        """Which vertices of the body lie well under the shirt, away from its openings."""
        hidden = np.zeros(len(self.b.v), bool)
        if "tunic_v" not in self.wear:
            return hidden
        v, f = self.wear["tunic_v"], self.wear["tunic_f"]
        tree = BVHTree.FromPolygons([Vector(x) for x in v], [list(map(int, q)) for q in f])
        rim = np.unique([i for a in edges_of([list(map(int, q)) for q in f]).items() if len(a[1]) == 1 for i in a[0]])
        near_rim = cKDTree(v[rim])
        n = normals(self.b.v, SKIN)
        for i in np.unique(SKIN):
            p = self.b.v[i]
            hit = tree.ray_cast(Vector(p), Vector(n[i]), 0.12)
            if hit[0] is None:
                # Or the skin has already come through it here.
                hit = tree.ray_cast(Vector(p), Vector(-n[i]), 0.045)
            if hit[0] is not None and near_rim.query(p)[0] > margin + hit[3]:
                hidden[i] = True
        return hidden

    def skin(self):
        f = S.head_faces(self.rig.w, self.rig.index)
        self.hidden = self.under_cloth()
        f = f[~self.hidden[f].all(1)]
        c = S.corners(f)
        used = np.unique(f)
        new = -np.ones(len(self.b.v), int)
        new[used] = np.arange(len(used))
        p = Part("skin", self.b.v[used], new[f], c.tolist())
        p.normal = normals(self.b.v, SKIN)[used]
        colour = np.ones((len(used), 4))
        # The inside of the mouth is dark and red; the picture shows the lips there.
        inside = np.zeros(len(self.b.v))
        i, w = mh.target(UNITS + "mouth-open")
        far = np.hypot(S.V0[:, 0], S.V0[:, 2] - S.MID[2] + 0.085)
        deep = (np.abs(S.V0[:, 0]) < 0.026) & (np.abs(S.V0[:, 1] - S.MID[1] + 0.066) < 0.022) & (np.abs(S.V0[:, 2] - S.MID[2] + 0.018) < 0.0265)  # and not the nape behind it
        inside[deep] = 1
        colour[:, 0] = 1 - 0.80 * inside[used]
        p.colour = colour
        p.base = used
        self.add(p, self.padded(self.rig.w[used]), "face")
        for l in H.lashes(self.h):
            l.v = self.up(l.v)
            self.add(l, self.rigid(len(l.v), "head"), "lash")
        # Hands and feet: tone by the vertex, the grain of the skin by a small repeating picture.
        w = self.rig.w
        idx = self.rig.index
        limb = np.zeros(len(w))
        for n, i in idx.items():
            if n.startswith(("hand", "f1", "f2", "f3", "f4", "f5", "twist", "foot", "toes")):
                limb += w[:, i]
        fore = w[:, idx["forearm.L"]] + w[:, idx["forearm.R"]]
        shin = w[:, idx["shin.L"]] + w[:, idx["shin.R"]]
        show = limb + 0.9 * fore + shin * (self.b.v[:, 1] < self.b.heads["foot.L"][1] + 0.10)
        f = SKIN[show[SKIN].min(1) > 0.5]
        used = np.unique(f)
        new = -np.ones(len(w), int)
        new[used] = np.arange(len(used))
        v = self.b.v[used]
        t = BASE.uv[BASE.fuv[BASE.faces("body")]][show[SKIN].min(1) > 0.5] * 9.0
        p = Part("limb", v, new[f], t.tolist())
        p.normal = normals(self.b.v, SKIN)[used]
        tone = np.array(S.LOOK[self.name]["tone"])
        flat_n = normals(self.b.flat, SKIN)[used]
        c = np.tile(tone, (len(used), 1))
        palm = np.zeros(len(used))
        for s in R.SIDES:
            n = self.rig.hand_frame[s][:, 1]
            on = sum(w[used][:, idx[b]] for b in idx if b.endswith("." + s) and b.startswith(("hand", "f1", "f2", "f3", "f4", "f5")))
            palm += np.clip(on, 0, 1) * S.smooth(0.15, 0.65, flat_n @ n)
        sole = (self.b.v[used][:, 1] < 0.02) * S.smooth(-0.3, -0.8, flat_n[:, 1])
        pale = np.clip(palm + sole, 0, 1)[:, None]
        c = c * (1 - pale) + (tone * np.array([1.16, 1.12, 1.10])) * pale
        # Knuckles and nails.
        for s in R.SIDES:
            for a in range(1, 6):
                for b in range(1, 4):
                    k = self.rig.head["f%d%d.%s" % (a, b, s)]
                    d = np.linalg.norm(self.b.flat[used] - k, axis=1) / self.b.scale
                    c *= 1 - (0.20 * np.exp(-(d / 0.0085) ** 2) * (1 - pale[:, 0]))[:, None] * np.array([0.7, 1.0, 1.0])
                tip, back = self.rig.tail["f%d3.%s" % (a, s)], self.rig.head["f%d3.%s" % (a, s)]
                way = (tip - back) / np.linalg.norm(tip - back)
                rel = self.b.flat[used] - (back * 0.32 + tip * 0.68)
                d = np.linalg.norm(rel - way * (rel @ way)[:, None] * 0.35, axis=1) / self.b.scale
                nail = np.exp(-(d / 0.0058) ** 4) * S.smooth(0.55, 0.85, -(flat_n @ self.rig.hand_frame[s][:, 1]))
                if a == 1:
                    nail *= 0
                c = c * (1 - 0.6 * nail[:, None]) + np.array([0.72, 0.53, 0.44]) * 0.6 * nail[:, None]
        old = S.LOOK[self.name]["age"]
        noise = S.fbm(self.b.flat[used] * 70, 3, 4)[:, None]
        c = c * (1 + (0.05 + 0.05 * old) * noise)
        dusty = S.smooth(0.10, 0.0, self.b.v[used][:, 1])[:, None]
        c = c * (1 - 0.22 * dusty) + np.array([0.56, 0.45, 0.33]) * 0.22 * dusty
        p.tone = np.clip(c, 0, 1)
        wl = self.rig.w[used]
        self.add(p, self.padded(wl), "limb")

    # ------------------------------------------------------------------ cloth

    def body_weights(self, v, allow, k=10, power=2.5):
        """Weights for cloth, taken from the nearest skin that `allow` admits."""
        on = np.nonzero(allow[:13380])[0]
        d, i = cKDTree(self.b.v[on]).query(v, k=k)
        w = 1 / np.maximum(d, 1e-3) ** power
        w /= w.sum(1, keepdims=True)
        got = (self.rig.w[on][i] * w[..., None]).sum(1)
        return self.padded(got)

    def cloth(self):
        idx = self.rig.index
        w = self.rig.w
        side_arm = {s: w[:, [idx[n + "." + s] for n in ("upperarm", "forearm", "twist")]].sum(1) for s in R.SIDES}
        hand = sum(w[:, i] for n, i in idx.items() if n.startswith(("hand", "f1", "f2", "f3", "f4", "f5")))
        arm = side_arm["L"] + side_arm["R"]
        legs = sum(w[:, i] for n, i in idx.items() if n.startswith(("thigh", "shin", "foot", "toes")))
        wears = CLOTH[self.name]
        hip_y = self.b.heads["thigh.L"][1]
        if self.stance == "sister_sat":
            self.cut_trousers()
        for kind in ("legs", "wrap", "tunic", "over"):
            if kind + "_v" not in self.wear:
                continue
            v, f, uv, part = (self.wear[kind + x] for x in ("_v", "_f", "_uv", "_part"))
            stuff, tint = wears[kind]
            v = v.copy()
            if kind == "tunic":
                v = self.ironed(v, f, part)
                if self.kind in ("father", "grandfather", "reader", "sister"):
                    v = self.collar(v, f, part)
                    # What the solver pushed up inside the neckline, or stood on end along it, is cut away.
                    angles, ring = self.neckline
                    axis = np.array([0.0, self.b.heads["neck"][2] + 0.010])
                    c3 = v[f].mean(1)
                    a3 = np.arctan2(c3[:, 0] - axis[0], c3[:, 2] - axis[1]) % (2 * np.pi)
                    lay = lambda k: np.interp(a3, np.append(angles, 2 * np.pi), np.append(ring[:, k], ring[0, k]))
                    far = np.hypot(lay(0) - axis[0], lay(2) - axis[1])
                    own = np.hypot(c3[:, 0] - axis[0], c3[:, 2] - axis[1])
                    k3 = self.b.scale
                    stray = (np.abs(c3[:, 1] - lay(1)) < 0.05 * k3) & (((own < far - 0.0015 * k3) & (c3[:, 1] > lay(1) - 0.014 * k3)) | ((own < far + 0.022 * k3) & (c3[:, 1] > lay(1) + 0.0045 * k3)))
                    f, uv = f[~stray], uv[~stray]
            if kind == "over" and self.kind in ("mother", "neighbour"):
                v = self.hang_end(v, self.wear["over_start"], uv)
            if kind == "over":
                v, f, uv, part = self.finer(v, f, uv)
            if kind == "tunic":
                got = self.body_weights(v, (arm < 0.35) & (hand < 0.1) & (legs < 0.98))
                for n, s in ((1, "L"), (2, "R")):
                    m = part == n
                    got[m] = self.body_weights(v[m], (side_arm[s] > 0.05) & (hand < 0.5))
                got = smooth_weights(got, [list(map(int, q)) for q in f], 14)
            elif kind == "over":
                # A chadar lies on the arms and goes with them; a dupatta hangs from head, shoulders and back.
                got = self.body_weights(v, (arm < (0.45 if self.kind == "grandfather" else 0.05)) & (hand < 0.1) & (legs < 0.3), k=16, power=1.6)
                got = smooth_weights(got, [list(map(int, q)) for q in f], 24)
            else:
                got = self.body_weights(v, (arm < 0.05) & (hand < 0.05))
                got = smooth_weights(got, [list(map(int, q)) for q in f], 10 if kind == "legs" else 40)
            # Below the hips cloth follows both legs, and each less than the leg itself.
            if kind in ("tunic", "wrap") and not self.seated:
                low = S.smooth(hip_y + 0.06, hip_y - 0.12, v[:, 1])[:, None]
                x = S.smooth(-0.13, 0.13, v[:, 0])
                own = np.zeros_like(got)
                ease = 0.80
                own[:, idx["thigh.L"]] = x * ease
                own[:, idx["thigh.R"]] = (1 - x) * ease
                own[:, idx["hips"]] = 1 - ease
                if kind == "tunic" and self.kind not in ("mother", "neighbour", "sister"):
                    # A finger's breadth between shirt and tehmat, for the stride.
                    out = v - np.array([0, 0, self.b.heads["hips"][2]])
                    out[:, 1] = 0
                    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
                    v = v + out * 0.011 * low
                got = got * (1 - low) + own * low
            keep = np.ones(len(f), bool)
            if kind in ("legs", "wrap") and not self.seated:
                hem = np.percentile(self.wear["tunic_v"][self.wear["tunic_part"] == 0][:, 1], 3)
                keep = v[f][:, :, 1].min(1) < hem + (0.075 if self.kind == "sister" else 0.16) * self.b.scale
            f, uv = f[keep], uv[keep]
            used = np.unique(f)
            new = -np.ones(len(v), int)
            new[used] = np.arange(len(used))
            v, got, part_ids, f = v[used], got[used], part[used], new[f]
            scale = REPEAT[stuff]
            got = moves.extra_weights(self, kind, v, got)
            p = Part(stuff, v, f, (uv / scale).tolist())
            p.tint = tint
            p.place = kind
            loose = np.zeros(len(v))
            if kind in ("tunic", "wrap") and not self.seated:
                loose = S.smooth(hip_y + 0.05, hip_y - 0.35, v[:, 1]) * (1.0 if kind == "tunic" else 0.6)
                if kind == "tunic":
                    loose = np.maximum(loose, 0)
            if kind == "over":
                near = self.skin_tree.query(v)[0]
                loose = S.smooth(0.03, 0.13, near)
                size = np.array([uv[..., 0].max(), uv[..., 1].max()])
                p.border = self.border(uv, size)
            p.colour[:, 3] = loose
            p, got, near = self.thin_out(p, got, {"legs": 0.42 if self.stance != "sister_sat" else 0.80, "wrap": 0.40, "over": 0.16, "tunic": 0.50}[kind])
            if kind == "tunic":
                # Drawing in the collar and thinning out the cloth can lay it under the skin again.
                import tailor as T
                piece = T.Piece(np.asarray(p.v, float).copy(), np.array([(list(q) + [q[-1]])[:4] for q in p.f]), np.zeros((len(p.v), 2)))
                # Against the trunk alone: a forearm held before the breast is no reason to push the shirt out to it.
                trunk = SKIN[(arm + hand)[SKIN].max(1) < 0.30]
                T.around(piece, self.b.v, faces=trunk, room=0.0075, rounds=8)
                high = S.smooth(self.b.heads["chest"][1] - 0.02, self.b.heads["chest"][1] + 0.05, piece.v[:, 1])[:, None]
                high = high * (np.linalg.norm(piece.v - np.asarray(p.v), axis=1, keepdims=True) < 0.040 * self.b.scale) * (part_ids[near] == 0)[:, None]
                p.v = np.asarray(p.v) * (1 - high) + piece.v * high
                if self.kind in ("father", "grandfather", "reader", "sister"):
                    # No corner of the seam stands up beside the neck.
                    angles, ring = self.neckline
                    mid = np.array([0.0, self.b.heads["neck"][2] + 0.010])
                    a = np.arctan2(p.v[:, 0] - mid[0], p.v[:, 2] - mid[1]) % (2 * np.pi)
                    lay = [np.interp(a, np.append(angles, 2 * np.pi), np.append(ring[:, c], ring[0, c])) for c in range(3)]
                    away = np.hypot(p.v[:, 0] - mid[0], p.v[:, 2] - mid[1]) - np.hypot(lay[0] - mid[0], lay[2] - mid[1])
                    top = lay[1] + (0.0035 - 0.10 * np.maximum(away, 0)) * self.b.scale
                    close = away < 0.042 * self.b.scale
                    p.v[:, 1] = np.where(close, np.minimum(p.v[:, 1], np.maximum(top, lay[1] - 0.004)), p.v[:, 1])
                p, got = self.finish_tunic(p, got, part_ids[near])
            p, got = self.hem(p, got)
            self.add(p, got)
        if self.kind in ("mother", "neighbour") and not self.seated:
            self.under_the_shawl(arm + hand)

    def under_the_shawl(self, arms):
        """Folded arms push a crease of the shirt through the dupatta that lies over it. It is laid back under."""
        shirt = next(p for p in self.parts if getattr(p, "place", "") == "tunic")
        over = next(p for p in self.parts if getattr(p, "place", "") == "over")
        tri = lambda p: [t for q in p.f for t in ([q[0], q[1], q[2]], [q[0], q[2], q[-1]]) if len(set(t)) == 3]
        cloth = BVHTree.FromPolygons([Vector(x) for x in over.v], [list(map(int, t)) for t in tri(over)])
        trunk = SKIN[arms[SKIN].max(1) < 0.30]
        skin = BVHTree.FromPolygons([Vector(x) for x in self.b.v], [list(map(int, q)) for q in trunk])
        idx = self.rig.index
        sleeve = sum(shirt.w[:, i] for n, i in idx.items() if n.startswith(("upperarm", "forearm", "twist", "hand")))
        v = np.array(shirt.v, float)
        low, high, z = self.b.heads["hips"][1] + 0.10, self.b.heads["neck"][1], self.b.heads["chest"][2]
        for i in np.nonzero((v[:, 1] > low) & (v[:, 1] < high) & (sleeve < 0.55))[0]:
            c = np.array([0.0, v[i, 1], z])
            d = v[i] - c
            far = np.linalg.norm(d)
            if far < 0.02:
                continue
            d /= far
            hit = cloth.ray_cast(Vector(c), Vector(d), 0.40)
            if hit[0] is None or far < hit[3] - 0.004 or far - hit[3] > 0.09:
                continue
            body = skin.ray_cast(Vector(c + d * 0.40), Vector(-d), 0.40)
            least = 0.40 - body[3] + 0.0025 if body[0] is not None else 0.0
            v[i] = c + d * max(hit[3] - 0.004, min(least, far))
        shirt.v = v

    def hang_end(self, v, laid, uv):
        """The end thrown over the shoulder hangs down the back as it was laid. The solver, which has it lie on another
        fold of the same cloth, pushes it off to the side."""
        across = int(round(uv[..., 1].max() / (uv[0, 1, 1] - uv[0, 0, 1] if uv[0, 1, 1] != uv[0, 0, 1] else 0.015)))
        across = next(n for n in range(across - 3, across + 6) if n > 4 and len(v) % n == 0 and np.abs(np.diff(laid.reshape(-1, n, 3)[5], axis=0)).max() < 0.06)
        a, b = v.reshape(-1, across, 3), laid.reshape(-1, across, 3)
        rows = len(a)
        late = np.arange(rows) > rows * 0.6
        top = np.where(late, b[:, across // 2, 1], -1).argmax()
        u = S.smooth(top + 1, top + 13, np.arange(rows))
        # The other end, behind the left shoulder.
        early = np.nonzero(b[: rows // 2, across // 2, 1] > self.b.heads["upperarm.L"][1] - 0.02)[0][0]
        u = np.maximum(u, S.smooth(early + 3, early - 9, np.arange(rows)))[:, None, None]
        return (a * (1 - u) + b * u).reshape(-1, 3)

    def ironed(self, v, f, part):
        """Takes out the crumbs the solver leaves in sleeves, and the corners where they are set in."""
        import tailor as T
        e = np.array(list(edges_of([list(map(int, q)) for q in f])))
        n = np.bincount(e.ravel(), minlength=len(v)).astype(float)[:, None]
        rim = np.unique([i for k, d in edges_of([list(map(int, q)) for q in f]).items() if len(d) == 1 for i in k])
        for s, name in ((1, "L"), (-1, "R")):
            j = self.b.heads["upperarm." + name]
            corner = np.exp(-(np.linalg.norm((v - j) * [1, 1, 0.6], axis=1) / (0.095 * self.b.scale)) ** 2)
            share = np.maximum(corner, 0.55 * (part == (1 if s > 0 else 2)))
            share[rim] = 0
            for r in range(9):
                total = np.zeros_like(v)
                np.add.at(total, e[:, 0], v[e[:, 1]])
                np.add.at(total, e[:, 1], v[e[:, 0]])
                part_of = share if r < 3 else np.where(corner > 0.35, corner * (share > 0), 0)
                v = v * (1 - 0.5 * part_of[:, None]) + total / n * (0.5 * part_of[:, None])
        p = T.Piece(v, f, np.zeros((len(v), 2)))
        T.around(p, self.b.v, room=0.0065, rounds=5)
        return p.v

    def collar(self, v, f, part):
        """Draws the cut edge of the shirt in to the root of the neck."""
        e = [d[0] for d in edges_of([list(map(int, q)) for q in f]).values() if len(d) == 1]
        neck, k = self.b.heads["neck"], self.b.scale
        rim = np.unique([i for a in e for i in a])
        rim = rim[(part[rim] == 0) & (np.abs(v[rim, 0]) < 0.13) & (v[rim, 1] > neck[1] - 0.12)]
        skin = self.b.v[:13380]
        near = skin[(np.abs(skin[:, 1] - neck[1]) < 0.10) & (np.abs(skin[:, 0]) < 0.10 * k)]
        mid = np.array([0.0, neck[2] + 0.010])

        def ring_at(a):
            # Lower in front, at the hollow of the throat, than at the nape.
            y = neck[1] + (0.012 - 0.040 * (0.5 + 0.5 * np.cos(a)) ** 1.5) * k
            ring = near[np.abs(near[:, 1] - y) < 0.012 * k]
            b = np.arctan2(ring[:, 0] - mid[0], ring[:, 2] - mid[1])
            d = np.abs(np.angle(np.exp(1j * (b - a))))
            r = np.linalg.norm(ring[d < 0.30][:, [0, 2]] - mid, axis=1)
            r = (np.median(r) if len(r) else 0.062 * k) + 0.0085 * k
            return np.array([mid[0] + np.sin(a) * r, y, mid[1] + np.cos(a) * r])

        angles = np.linspace(0, 2 * np.pi, 53)[:-1]
        circle = np.array([ring_at(a) for a in angles])
        for _ in range(3):
            circle = circle * 0.5 + 0.25 * (np.roll(circle, 1, 0) + np.roll(circle, -1, 0))
        self.neckline = angles, circle
        at = np.arctan2(v[rim, 0] - mid[0], v[rim, 2] - mid[1]) % (2 * np.pi)
        goal = np.stack([np.interp(at, np.append(angles, 2 * np.pi), np.append(circle[:, c], circle[0, c])) for c in range(3)], 1)
        move = goal - v[rim]
        for _ in range(3):
            order = np.argsort(np.arctan2(v[rim, 0] - mid[0], v[rim, 2] - mid[1]))
            m = move[order]
            move[order] = m * 0.5 + 0.25 * (np.roll(m, 1, 0) + np.roll(m, -1, 0))
        d, i = cKDTree(v[rim]).query(v, k=5)
        w = 1 / np.maximum(d, 1e-4) ** 2
        w /= w.sum(1, keepdims=True)
        fall = np.exp(-(d[:, 0] / (0.045 * k)) ** 2) * (np.abs(v[:, 1] - neck[1]) < 0.22)
        return v + (move[i] * w[..., None]).sum(1) * fall[:, None]

    def finer(self, v, f, uv):
        """Once divided, so that a fold seen against the light is round."""
        me = bpy.data.meshes.new("fine")
        me.from_pydata(v.tolist(), [], [list(map(int, q)) for q in f])
        me.uv_layers.new(name="a", do_init=False).data.foreach_set("uv", np.asarray(uv, float).reshape(-1, 2).ravel())
        ob = bpy.data.objects.new("fine", me)
        bpy.context.scene.collection.objects.link(ob)
        m = ob.modifiers.new("s", "SUBSURF")
        m.levels = m.render_levels = 1
        m.uv_smooth = "NONE"
        done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        nv = np.empty(len(done.vertices) * 3)
        done.vertices.foreach_get("co", nv)
        nf = np.array([tuple(p.vertices) for p in done.polygons])
        nuv = np.empty(len(done.loops) * 2)
        done.uv_layers["a"].data.foreach_get("uv", nuv)
        bpy.data.objects.remove(ob)
        nv = nv.reshape(-1, 3)
        return nv, nf, nuv.reshape(-1, 4, 2), np.zeros(len(nv), int)

    def thin_out(self, p, w, share):
        """Fewer triangles where cloth lies flat; folds keep theirs, and shading stays that of the full cloth."""
        import bmesh
        quad = np.array([(q + (q[-1],))[:4] for q in p.f])
        n = normals(p.v, quad)
        me = bpy.data.meshes.new("thin")
        me.from_pydata(p.v.tolist(), [], [list(dict.fromkeys(q)) for q in p.f])
        flat = [t for q, c in zip(p.f, p.uv) for t in [c[q.index(i)] for i in dict.fromkeys(q)]]
        me.uv_layers.new(name="a").data.foreach_set("uv", np.array(flat, float).ravel())
        has = hasattr(p, "border")
        if has:
            flat = [(p.border[k][q.index(i)], 0.0) for k, q in enumerate(p.f) for i in dict.fromkeys(q)]
            me.uv_layers.new(name="b").data.foreach_set("uv", np.array(flat, float).ravel())
        ob = bpy.data.objects.new("thin", me)
        bpy.context.scene.collection.objects.link(ob)
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio, m.use_collapse_triangulate = share, False
        if has:
            # The border is what the eye follows: leave it smooth.
            g = ob.vertex_groups.new(name="free")
            near_edge = np.full(len(p.v), 1.0)
            for q, e in zip(p.f, p.border):
                for i, x in zip(q, e):
                    near_edge[i] = min(near_edge[i], x)
            for i, x in enumerate(near_edge):
                g.add([i], 0.0 if x < 0.012 else 1.0, "REPLACE")
            m.vertex_group = "free"
        done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        v = np.empty(len(done.vertices) * 3)
        done.vertices.foreach_get("co", v)
        v = v.reshape(-1, 3)
        uv = np.empty(len(done.loops) * 2)
        done.uv_layers["a"].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2)
        if has:
            edge = np.empty(len(done.loops) * 2)
            done.uv_layers["b"].data.foreach_get("uv", edge)
            edge = edge.reshape(-1, 2)[:, 0]
        near = cKDTree(p.v).query(v)[1]
        f, t, b = [], [], []
        for poly in done.polygons:
            at = list(poly.loop_indices)
            f.append(tuple(poly.vertices))
            t.append(tuple(map(tuple, uv[at])))
            if has:
                e = list(edge[at])
                b.append((e + [e[-1]] * 4)[:4])
        q = Part(p.stuff, v, f, t, p.colour[near])
        q.normal = n[near]
        for k in ("tint", "place"):
            if hasattr(p, k):
                setattr(q, k, getattr(p, k))
        if has:
            q.border = np.array(b)
        bpy.data.objects.remove(ob)
        return q, w[near], near

    def cut_trousers(self):
        """Folded legs crumple a simulated salwar into the lap. Hers is cut to the sitting child instead: full at thigh
        and knee, closed to the ankle, with the folds drawn from the hip to the knee and round the back of it."""
        idx, w, k = self.rig.index, self.rig.w, self.b.scale
        f = BASE.f[BASE.faces("helper-tights")]
        leg = sum(w[:, idx["%s.%s" % (n, s)]] for n in ("thigh", "shin", "foot") for s in R.SIDES)
        flat = self.b.flat
        ankle = self.rig.head["foot.L"][1]
        keep = (leg[f].min(1) > 0.02) & (flat[f][:, :, 1].min(1) > ankle + 0.012 * k)
        f = f[keep]
        used = np.unique(f)
        new = -np.ones(len(w), int)
        new[used] = np.arange(len(used))
        v, nf, nuv, _ = self.finer(self.b.v[used], new[f], BASE.uv[BASE.fuv[BASE.faces("helper-tights")]][keep] * 1.6)
        old, _, _, _ = self.finer(flat[used], new[f], BASE.uv[BASE.fuv[BASE.faces("helper-tights")]][keep] * 1.6)
        q = np.array(nf)
        side = np.sign(old[:, 0])
        hip, knee, foot = (self.rig.head[n + ".L"] for n in ("thigh", "shin", "foot"))
        down = np.clip((hip[1] - old[:, 1]) / (hip[1] - foot[1]), 0, 1)
        around = np.arctan2(old[:, 0] - side * hip[0], old[:, 2] - hip[2])
        full = 0.0085 * S.smooth(0.0, 0.25, down) * S.smooth(1.0, 0.86, down) + 0.0065
        fold = 0.0055 * np.sin(7 * around + 9 * down + side) * S.smooth(0.05, 0.3, down) + 0.0045 * np.sin(38 * down + 2.5 * around) * np.exp(-((down - 0.5) / 0.16) ** 2) + 0.004 * np.sin(11 * around) * S.smooth(0.78, 0.95, down)
        e = np.array(list(edges_of([list(map(int, x)) for x in q])))
        count = np.bincount(e.ravel(), minlength=len(v)).astype(float)[:, None]
        import tailor as T
        for r in range(8):
            n = normals(v, q)
            v = v + n * ((full + fold) / 8 * k)[:, None]
            total = np.zeros_like(v)
            np.add.at(total, e[:, 0], v[e[:, 1]])
            np.add.at(total, e[:, 1], v[e[:, 0]])
            v = v * 0.45 + total / count * 0.55
        for r in range(5):
            total = np.zeros_like(v)
            np.add.at(total, e[:, 0], v[e[:, 1]])
            np.add.at(total, e[:, 1], v[e[:, 0]])
            v = v * 0.4 + total / count * 0.6
        n = normals(v, q)
        v = v + n * (fold * 1.1 * k)[:, None]
        p = T.Piece(v, q, np.zeros((len(v), 2)))
        T.around(p, self.b.v, room=0.007, rounds=10)
        for r in range(7):
            total = np.zeros_like(p.v)
            np.add.at(total, e[:, 0], p.v[e[:, 1]])
            np.add.at(total, e[:, 1], p.v[e[:, 0]])
            p.v = p.v * 0.4 + total / count * 0.6
        T.around(p, self.b.v, room=0.003, rounds=3)
        v = p.v
        v[:, 1] = np.maximum(v[:, 1], 0.003)
        self.wear["legs_v"], self.wear["legs_f"], self.wear["legs_uv"], self.wear["legs_part"] = v, q, nuv, np.where(side > 0, 1, 2)

    def border(self, uv, size):
        """Distance to the nearest edge of the sheet, in metres, for each corner."""
        return np.minimum(np.minimum(uv[..., 1], size[1] - uv[..., 1]), np.minimum(uv[..., 0], size[0] - uv[..., 0]))

    def hem(self, p, w, deep=0.0032):
        """Turns every free edge inward, so that cloth has a thickness where it ends."""
        e = [d[0] for d in edges_of(p.f).values() if len(d) == 1]
        n = normals(p.v, np.array([(q + (q[-1],))[:4] for q in p.f]))
        rim = np.unique([i for a in e for i in a])
        at = {i: len(p.v) + k for k, i in enumerate(rim)}
        uv_of = {}
        for q, c in zip(p.f, p.uv):
            for i, u in zip(q, c):
                uv_of[i] = u
        p.v = np.concatenate([p.v, p.v[rim] - n[rim] * deep])
        c = p.colour[rim].copy()
        c[:, 0] *= 0.75
        p.colour = np.concatenate([p.colour, c])
        if p.normal is not None:
            p.normal = np.concatenate([p.normal, p.normal[rim]])
        w = np.concatenate([w, w[rim]])
        extra = 0
        for a, b in e:
            p.f.append((b, a, at[a], at[b]))
            p.uv.append((uv_of[b], uv_of[a], uv_of[a], uv_of[b]))
            extra += 1
        if hasattr(p, "border"):
            p.border = np.concatenate([p.border, np.zeros((extra, 4))])
        return p, w

    def finish_tunic(self, p, w, part):
        """Neckband, breast placket and three buttons."""
        trunk = p.v[part == 0]
        e = [d[0] for d in edges_of(p.f).values() if len(d) == 1]
        neck_y = np.percentile(trunk[:, 1], 90)
        ahead = {}
        for a, b in e:
            ahead[a] = b
        best, seen = None, set()
        for first in list(ahead):
            if first in seen:
                continue
            loop, i = [first], ahead.get(first)
            seen.add(first)
            while i is not None and i != first and i not in seen:
                loop.append(i)
                seen.add(i)
                i = ahead.get(i)
            y = p.v[loop][:, 1].mean()
            if i == first and len(loop) > 12 and np.abs(p.v[loop][:, 0]).max() < 0.16 and (best is None or y > best[0]):
                best = (y, loop)
        if best is None:
            print(self.name, "no neckline found")
            return p, w
        loop = best[1]
        # Which way the cloth lies from the edge: toward the neighbours that are not on it.
        ring = set(loop)
        inward = {i: [] for i in loop}
        for q in p.f:
            for i in q:
                if i in ring:
                    inward[i] += [j for j in q if j not in ring]
        line = p.v[loop]
        away = np.array([(p.v[inward[i]].mean(0) if inward[i] else p.v[i]) - p.v[i] for i in loop])
        n = normals(p.v, np.array([(q + (q[-1],))[:4] for q in p.f]))[loop]
        smooth_line = line.copy()
        for _ in range(8):
            smooth_line = smooth_line * 0.5 + 0.25 * (np.roll(smooth_line, 1, 0) + np.roll(smooth_line, -1, 0))
            away = away * 0.5 + 0.25 * (np.roll(away, 1, 0) + np.roll(away, -1, 0))
            n = n * 0.5 + 0.25 * (np.roll(n, 1, 0) + np.roll(n, -1, 0))
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        away -= n * (away * n).sum(1, keepdims=True)
        away /= np.maximum(np.linalg.norm(away, axis=1, keepdims=True), 1e-6)
        tree = BVHTree.FromPolygons([Vector(x) for x in p.v], [list(dict.fromkeys(q)) for q in p.f])

        def on(point, lift, i):
            q, m, _, _ = tree.find_nearest(Vector(point))
            q = np.array(q) if q is not None and np.linalg.norm(np.array(q) - point) < 0.020 else point
            return q + n[i] * lift

        if hasattr(self, "neckline"):
            angles, smooth_line = self.neckline
            out = np.stack([np.sin(angles), np.zeros(len(angles)), np.cos(angles)], 1)
            n = out * 0.35 + np.array([0, 0.94, 0])
            away = out * 0.94 - np.array([0, 0.35, 0])
            loop = list(range(len(angles)))
        men = self.kind in ("father", "grandfather", "reader")
        wide = (0.023 if men else 0.018) * self.b.scale
        rows = [smooth_line - away * 0.0015 + n * 0, *[np.array([on(q + away[i] * wide * t, 0.0024, i) for i, q in enumerate(smooth_line)]) for t in (0.02, 0.5, 1.0)],
                np.array([on(q + away[i] * wide * 1.04, -0.0015, i) for i, q in enumerate(smooth_line)])]
        for n_row in range(1, len(rows)):
            # Where the seam of the shoulder lets the band down on one side and not on the other it would be torn.
            for _ in range(5):
                rows[n_row] = rows[n_row] * 0.5 + 0.25 * (np.roll(rows[n_row], 1, 0) + np.roll(rows[n_row], -1, 0))
        if men:
            rise = np.array([0, 0.013 * self.b.scale, 0])
            rows = [smooth_line + rise - away * 0.003, smooth_line + rise * 0.9 - away * 0.001] + rows[1:]
        pts = np.stack(rows + [], 1)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(smooth_line, axis=0), axis=1))])
        rep = REPEAT[p.stuff]
        uv = np.stack([np.repeat(s[:, None], pts.shape[1], 1), np.tile(np.arange(pts.shape[1]) * 0.006, (len(s), 1))], 2) / rep
        band = H.grid(p.stuff, pts, uv, closed=False)
        q = H.grid(p.stuff, np.stack([pts[-1], pts[0]]), np.stack([uv[-1], uv[-1] + 0.1]))
        band = join(p.stuff, [band, q])
        band.colour[:, 0] = 0.94
        band.colour[:, 3] = 0
        front = max(range(len(loop)), key=lambda i: smooth_line[i][2] - 6 * abs(smooth_line[i][0]))
        x0, y0 = 0.0, smooth_line[front][1]
        pieces = [band]
        long = {"mother": 0.10, "neighbour": 0.12, "sister": 0.07}.get(self.kind, 0.19) * self.b.scale
        half = 0.0135 * self.b.scale
        strip = np.zeros((5, 15, 3))
        suv = np.zeros((5, 15, 2))
        front_z = trunk[:, 2].max() + 0.05

        def hit(x, y, lift):
            a = tree.ray_cast(Vector((x, y, front_z)), Vector((0, 0, -1)))
            return (np.array(a[0]) + np.array([0, 0.0, lift])) if a[0] is not None else None

        for i, x in enumerate((-1.04, -1, 0, 1, 1.04)):
            for j in range(15):
                y = y0 + 0.002 - long * j / 14
                on_it = hit(x0 + x * half, y, -0.0015 if abs(x) > 1.01 else 0.0024)
                strip[i, j] = np.nan if on_it is None else on_it
                suv[i, j] = (x * half / rep, y / rep)
            # Above the edge there is no cloth to lie on: the band begins where the shirt does.
            for j in range(13, -1, -1):
                if np.isnan(strip[i, j]).any():
                    strip[i, j] = strip[i, j + 1]
            strip[i] = np.where(np.isnan(strip[i]), np.nanmin(strip[i], axis=0), strip[i])
        c = np.ones((5, 15, 4))
        c[..., 0] = 0.95
        c[2, :, 0] = 0.62
        c[..., 3] = 0
        pieces.append(H.grid(p.stuff, strip, suv, c, flip=True))
        plain = join(p.stuff, pieces)
        extra_w = self.body_weights(plain.v, (self.rig.w[:, [self.rig.index["upperarm.L"], self.rig.index["upperarm.R"]]].sum(1) < 0.2))
        # The trimming goes with the cloth it lies on.
        near = cKDTree(p.v).query(plain.v, k=3)[1]
        extra_w = w[near].mean(1)
        at = len(p.v)
        p.trim = (at, at + len(plain.v))
        if p.normal is not None:
            under = p.normal[near].mean(1)
            p.normal = np.concatenate([p.normal, under / np.maximum(np.linalg.norm(under, axis=1, keepdims=True), 1e-6)])
        p.v = np.concatenate([p.v, plain.v])
        p.f += [tuple(i + at for i in q) for q in plain.f]
        p.uv += plain.uv
        p.colour = np.concatenate([p.colour, plain.colour])
        w = np.concatenate([w, extra_w])
        buttons = []
        for k in range(3 if self.kind != "sister" else 2):
            y = y0 - long * (0.12 + 0.34 * k)
            m = hit(0.0022, y, 0.0034)
            if m is None:
                continue
            r = 0.0047 * self.b.scale
            t = np.linspace(0, 2 * np.pi, 11)
            pts = np.stack([np.stack([m + np.array([np.cos(a) * r * q, np.sin(a) * r * q, dz]) for q, dz in ((1.0, -0.002), (1.0, 0.0008), (0.72, 0.0012), (0.55, 0.0004), (0.0, 0.0004))]) for a in t])
            buttons.append(H.grid("bone", pts, np.zeros((11, 5, 2)), flip=True))
        b = join("bone", buttons)
        bw = w[cKDTree(p.v).query(b.v)[1]]
        self.add(b, bw)
        return p, w

    # ------------------------------------------------------------------ head

    def under_the_veil(self, v):
        """Hair that the solver let through a dupatta is laid flat again."""
        over = [p for p in self.parts if getattr(p, "place", "") == "over"]
        if not over:
            return v
        p = over[0]
        faces = [t for q in p.f for t in ([q[0], q[1], q[2]], [q[0], q[2], q[-1]]) if len(set(t)) == 3]
        tree = BVHTree.FromPolygons([Vector(x) for x in p.v], [list(map(int, t)) for t in faces])
        c = self.b.heads["head"] + np.array([0.0, 0.085, 0.012]) * self.b.scale
        v = np.array(v, float)
        for i, x in enumerate(v):
            d = x - c
            far = np.linalg.norm(d)
            hit = tree.ray_cast(Vector(c), Vector(d / far), 0.25)
            if hit[0] is not None and far > hit[3] - 0.0065:
                v[i] = c + d / far * max(hit[3] - 0.0065, far * 0.80)
        return v

    def on_head(self, part, bone="head", kind="rest"):
        part.v = self.up(part.v)
        if part.stuff in ("comb", "hair"):
            part.v = self.under_the_veil(part.v)
        if part.normal is not None:
            part.normal = part.normal @ self.turned.T
        self.add(part, self.rigid(len(part.v), bone), kind)

    def hair(self):
        h, n, like = self.h, self.name, self.kind
        for e in H.eyes(h):
            self.on_head(e, e.bone, "eye")
        if like in ("mother", "sister", "neighbour"):
            for p in H.combed(h, 1.0, end_az=168 if like != "sister" else 138, end_el=(-6, -30) if like != "sister" else (-14, -34)):
                self.on_head(p)
        elif "turban" not in CLOTH[n]:
            for p in H.cropped(h, 1.0, *{"lampman": (1.0, 0.026), "runner": (1.35, -0.030)}.get(n, (1.0, 0.026))):
                self.on_head(p)
        if like == "sister":
            self.plaits()
        if n == "grandfather":
            self.on_head(H.brows(h, 40, 0.95, 1.15, 0.40, 0.8), kind="brow")
        if n in MOUSTACHE:
            many, long, droop = MOUSTACHE[n]
            self.on_head(H.moustache(h, many, 1.0, long, droop))
        if n in BEARD:
            many, long, short = BEARD[n]
            p = H.beard(h, many, 1.0, long, short)
            self.on_head(p)
            # Its end lies on the breast and lags behind the head.
            free = S.smooth(-0.135, -0.24, (p.v[:, 1] - np.concatenate(self.b.eyes())[:, 1].mean()) / self.b.scale)
            w = self.parts[-1].w
            w[:, self.column("head")] = 1 - 0.55 * free
            w[:, self.column("ribs")] = 0.55 * free
        if "turban" in CLOTH[n]:
            stuff, tint = CLOTH[n]["turban"]
            wraps, full, tilt = PAGRI[n]
            p = H.pagri(h, wraps=wraps, full=full, seed=sum(map(ord, n)), tilt=tilt)
            rep = REPEAT[stuff]
            p.uv = [tuple((a / rep, b / rep) for a, b in c) for c in p.uv]
            p.stuff, p.tint, p.place = stuff, tint, "turban"
            p.colour[:, 3] = 0
            self.on_head(p)
        if n == "reader":
            self.on_head(H.glasses(h))
        if like in ("mother", "neighbour") and n != "devki":
            self.bangles()

    def bangles(self):
        for s, count in (("L", 4), ("R", 3)):
            a, b = self.b.heads["hand." + s], self.b.heads["twist." + s]
            way = (b - a) / np.linalg.norm(b - a)
            ref = np.cross(way, [0, 0, 1.0])
            ref /= np.linalg.norm(ref)
            other = np.cross(way, ref)
            near = self.b.v[:13380][self.rig.w[:13380, self.rig.index["twist." + s]] > 0.3]
            parts = []
            for k in range(count):
                c = a + way * (0.012 + 0.0052 * k)
                d = near - c
                along = d @ way
                ring = d[np.abs(along) < 0.010]
                ring = ring - np.outer(ring @ way, way)
                mid = c + ring.mean(0) + np.array([0, -0.0015, 0])
                r = np.linalg.norm(ring - ring.mean(0), axis=1).max() + 0.0032
                t = np.linspace(0, 2 * np.pi, 27)
                tilt = way * 0.0014 * np.sin(t * 1 + k * 2.1)[:, None]
                line = mid + ref * (np.cos(t) * r)[:, None] + other * (np.sin(t) * r)[:, None] + tilt
                g = H.tube("bangle" if k % 2 == 0 else "bangle2", line, 0.00165)
                parts.append(g)
            for g in parts:
                self.add(g, self.rigid(len(g.v), "twist." + s))

    def plaits(self):
        shirt = BVHTree.FromPolygons([Vector(x) for x in self.wear["tunic_v"]], self.wear["tunic_f"].tolist())
        h, k = self.h, self.b.scale
        for s, side in ((1, "L"), (-1, "R")):
            root = self.up(h.out(H.sphere(s * 136, -20), 0.004 * k))
            mid = self.b.heads["upperarm." + side]
            pts = [root, root + np.array([s * 0.004, -0.030, 0.004]) * k]
            for x, y, zz in ((0.62, 0.012, 0.045), (0.56, -0.050, 0.10), (0.52, -0.115, 0.12), (0.50, -0.175, 0.12)):
                q = np.array([mid[0] * x, mid[1] + y * k, mid[2] + zz])
                p, m, _, d = shirt.find_nearest(Vector(q))
                way = np.array([0, 0.3, 1.0]) if zz > 0.06 else np.array([0, 1.0, 0.35])
                hit = shirt.ray_cast(Vector(q + way * 0.12), Vector(-way))
                pts.append(np.array(hit[0]) + way / np.linalg.norm(way) * 0.0095 if hit[0] is not None else q)
            # Between those places a plait lies over the shoulder, not through it.
            from scipy.interpolate import CubicSpline
            pts = np.array(pts)
            t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
            pts = CubicSpline(t / t[-1], pts)(np.linspace(0, 1, 22))
            for _ in range(12):
                for i in range(2, len(pts)):
                    p, m, _, d = shirt.find_nearest(Vector(pts[i]))
                    p, m = np.array(p), np.array(m)
                    away = p - self.b.v[self.skin_tree.query(p)[1]]
                    m = m if m @ away >= 0 else -m
                    short = 0.0110 - (pts[i] - p) @ m
                    if short > 0 and np.linalg.norm(pts[i] - p) < 0.06:
                        pts[i] = pts[i] + m * short * 0.8
                pts[2:-1] = pts[2:-1] * 0.6 + 0.2 * (pts[1:-2] + pts[3:])
            strands, line = H.plait(h, pts, 1.0, r=0.0088)
            n1, n2 = "plait1." + side, "plait2." + side
            self.bone(n1, line(0.10), line(0.55), "head")
            self.bone(n2, line(0.55), line(1.0), n1)
            whole = join("comb", strands)
            t = cKDTree(line(np.linspace(0, 1, 200))).query(whole.v)[1] / 199
            w = np.zeros((len(whole.v), 96))
            ribs = self.column("ribs")
            # It hangs from the head but rests on the shirt.
            a, b, c = S.smooth(0.42, 0.10, t), 0, 0
            w[:, self.column("head")] = a
            w[:, ribs] = (1 - a) * 0.55
            m = S.smooth(0.45, 0.70, t)
            w[:, self.column(n1)] = (1 - a) * 0.45 * (1 - m)
            w[:, self.column(n2)] = (1 - a) * 0.45 * m
            self.add(whole, w)
            end = line(0.985)
            d = line(1.0) - line(0.93)
            d /= np.linalg.norm(d)
            rng = np.random.default_rng(3)
            count = 34
            way = d + rng.normal(0, 0.22, (count, 3))
            tuft = H.cards("hair", np.tile(end, (count, 1)) + rng.normal(0, 0.0022, (count, 3)), way, rng.normal(0, 1, (count, 3)), rng.uniform(0.022, 0.036, count) * k, np.full(count, 0.006) * k,
                           np.full(count, 2), np.full(count, 0.9), segments=3, soft=np.tile([0, 0.2, 1.0], (count, 1)))
            tw = np.zeros((len(tuft.v), 96))
            tw[:, ribs], tw[:, self.column(n2)] = 0.55, 0.45
            self.add(tuft, tw)
            bow = []
            for q in (1, -1):
                t2 = np.linspace(0, 1, 12)
                loop = end + np.stack([q * 0.026 * np.sin(np.pi * t2), 0.010 * np.sin(2 * np.pi * t2), 0.004 + 0.004 * np.sin(np.pi * t2)], 1) * k
                tail = end + np.stack([q * (0.004 + 0.010 * t2), -0.036 * t2, 0.005 + 0.002 * np.sin(5 * t2)], 1) * k
                for l in (loop, tail):
                    pts2 = np.stack([l + np.array([0, 0.0052, 0]) * k, l + np.array([0, 0.0, 0.0012]) * k, l - np.array([0, 0.0052, 0]) * k])
                    uv = np.stack(np.meshgrid(np.arange(3) * 0.06, t2 * 0.7, indexing="ij"), 2)
                    bow.append(H.grid("ribbon", pts2, uv))
            r = join("ribbon", bow)
            rw = np.zeros((len(r.v), 96))
            rw[:, ribs], rw[:, self.column(n2)] = 0.55, 0.45
            self.add(r, rw)

    # ------------------------------------------------------------------ shading from closeness

    def face_out(self):
        """Winding and shading agree everywhere, and cloth looks away from the body."""
        for p in self.parts:
            quad = np.array([(q + (q[-1],))[:4] for q in p.f])
            n = p.normal if p.normal is not None else normals(p.v, quad)
            if p.place if hasattr(p, "place") else False:
                if p.place in ("tunic", "legs", "wrap", "over"):
                    d, i = self.skin_tree.query(p.v)
                    out = ((p.v - self.b.v[i]) * n).sum(1)
                    if np.median(out) < 0:
                        n = -n
            p.normal = n
            g = np.cross(p.v[quad[:, 2]] - p.v[quad[:, 0]], p.v[quad[:, 3]] - p.v[quad[:, 1]])
            wrong = (g * n[quad].mean(1)).sum(1) < 0
            for k in np.nonzero(wrong)[0]:
                p.f[k], p.uv[k] = p.f[k][::-1], tuple(p.uv[k][::-1])
                if hasattr(p, "border"):
                    size = len(p.f[k])
                    p.border[k][:size] = p.border[k][:size][::-1].copy()

    def closeness(self, rays=40, far=0.30):
        v, f, at = [], [], 0
        for p in self.parts:
            if p.stuff in ("hair", "lash", "brow") or p.kind == "garment":
                continue
            v.append(p.v)
            first = getattr(p, "trim", (len(p.v), 0))
            f += [[i + at for i in dict.fromkeys(q)] for q in p.f if not any(first[0] <= i < first[1] for i in q)]
            at += len(p.v)
        v = np.concatenate(v)
        f = [q for q in f if len(q) > 2]
        tree = BVHTree.FromPolygons([Vector(x) for x in v], f)
        i = np.arange(rays) + 0.5
        phi, t = np.arccos(1 - 0.94 * i / rays), np.pi * (1 + 5 ** 0.5) * i
        dome = np.stack([np.cos(t) * np.sin(phi), np.sin(t) * np.sin(phi), np.cos(phi)], 1)
        for p in self.parts:
            if p.kind == "garment":
                p.n = normals(p.v, np.array(p.f))
                p.open = np.full(len(p.v), 0.92)
                continue
            quad = np.array([(q + (q[-1],))[:4] for q in p.f])
            n = p.normal if p.normal is not None else normals(p.v, quad)
            p.n = n
            open_ = np.ones(len(p.v))
            thin = p.stuff not in ("skin", "limb", "eye", "bone", "steel")
            for k, (x, m) in enumerate(zip(p.v, n)):
                a = np.cross(m, [0.0, 1.0, 0.0] if abs(m[1]) < 0.9 else [1.0, 0, 0])
                a /= max(np.linalg.norm(a), 1e-9)
                b = np.cross(m, a)
                ways = dome[:, :1] * a + dome[:, 1:2] * b + dome[:, 2:] * m
                start = Vector(x + m * (0.0035 if thin else 0.0025))
                total = 0.0
                for w in ways:
                    hit = tree.ray_cast(start, Vector(w), far)
                    if hit[0] is not None:
                        total += 1 - (hit[3] / far) ** 0.7
                open_[k] = 1 - total / rays
            p.open = np.clip(open_ * 1.08, 0.05, 1)
            trim = getattr(p, "trim", None)
            if trim is not None:
                a, b = trim
                near = cKDTree(p.v[:a]).query(p.v[a:b], k=3)[1]
                p.open[a:b] = np.maximum(p.open[a:b], p.open[:a][near].mean(1))

    # ------------------------------------------------------------------ faces

    def faces(self):
        """The ten shapes of the face, as movements of posed vertices."""
        k = self.b.scale / 10
        world = np.stack([self.b.world[n] for n in R.ORDER])[:, :3, :3]
        turn = np.einsum("vb,bij->vij", self.rig.w, world)
        out = {}
        for name, mix in FACES.items():
            d = np.zeros_like(self.b.v)
            for t, a in mix.items():
                i, w = mh.target(UNITS + t)
                d[i] += w * a * k
            out[name] = np.einsum("vij,vj->vi", turn, d)
        # A closing lid has to clear the front of the eye.
        for s, g in (("L", self.h.el), ("R", self.h.er)):
            c = self.up((g.max(0) + g.min(0)) / 2)
            r = np.linalg.norm(g - (g.max(0) + g.min(0)) / 2, axis=1).mean()
            for name in ("blink_" + s,):
                moved = np.linalg.norm(out[name], axis=1) > 0.0004
                p = self.b.v + out[name]
                d = p - c
                l = np.linalg.norm(d, axis=1)
                need = r * 1.020
                fix = moved & (l < need) & (l > r * 0.6)
                p[fix] = c + d[fix] / l[fix][:, None] * need
                out[name] = p - self.b.v
        return out


# ------------------------------------------------------------------ Blender

MATERIALS = {}


def material(p, who):
    name = p.stuff if not hasattr(p, "place") else "%s.%s" % (p.stuff, p.place)
    if p.kind == "brow" and getattr(p, "dark", False):
        name = "brow"
    if name not in MATERIALS:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        tint = getattr(p, "tint", (1, 1, 1))
        if p.stuff in ("hair", "comb"):
            tint = HAIR[who]
        if p.stuff == "ribbon":
            tint = CLOTH[who]["ribbon"]
        c = [((x + 0.055) / 1.055) ** 2.4 if x > 0.04 else x / 12.92 for x in tint]
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*c, 1)
        m.use_backface_culling = p.stuff in ("skin", "limb", "eye")
        MATERIALS[name] = m
    return MATERIALS[name]


def build(person, parts, name, shapes=None):
    v = np.concatenate([p.v for p in parts])
    n = np.concatenate([p.n for p in parts])
    w = np.concatenate([p.w for p in parts])
    f, uv, uv2, mats, at = [], [], [], [], 0
    slots = []
    for p in parts:
        m = material(p, person.name)
        if m not in slots:
            slots.append(m)
        s = slots.index(m)
        border = getattr(p, "border", None)
        for k, (q, t) in enumerate(zip(p.f, p.uv)):
            keep = [i for i in range(len(q)) if q[i] != q[i - 1]] if len(set(q)) == len(q) else sorted({x: i for i, x in reversed(list(enumerate(q)))}.values())
            if len(keep) < 3:
                continue
            f.append([q[i] + at for i in keep])
            uv += [t[i] for i in keep]
            uv2 += [(border[k][i] if border is not None else 1.0, 0.0) for i in keep]
            mats.append(s)
        at += len(p.v)
    me = bpy.data.meshes.new(name)
    me.from_pydata(z(v).tolist(), [], f)
    for m in slots:
        me.materials.append(m)
    me.polygons.foreach_set("material_index", mats)
    me.polygons.foreach_set("use_smooth", [True] * len(f))
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", np.array(uv, float).ravel())
    if any(hasattr(p, "border") for p in parts):
        me.uv_layers.new(name="Border").data.foreach_set("uv", np.array(uv2, float).ravel())
    c = np.concatenate([p.colour for p in parts])
    c[:, 1] = np.concatenate([p.open for p in parts])
    at = 0
    for p in parts:
        if hasattr(p, "tone"):
            # Limbs carry their own colour; closeness goes into alpha.
            c[at:at + len(p.v), :3] = p.tone
            c[at:at + len(p.v), 3] = p.open
        at += len(p.v)
    layer = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", c.ravel())
    me.color_attributes.active_color = layer
    me.normals_split_custom_set_from_vertices(z(n).tolist())
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    # At most four bones to a vertex, as the game's renderers want it.
    order = np.argsort(-w, axis=1)[:, :4]
    top = np.take_along_axis(w, order, 1)
    top = np.where(top < 0.012, 0, top)
    top /= np.maximum(top.sum(1, keepdims=True), 1e-9)
    groups = {}
    for i in range(len(v)):
        for b, x in zip(order[i], top[i]):
            if x > 0:
                groups.setdefault(int(b), []).append((i, float(x)))
    for b, rows in groups.items():
        g = ob.vertex_groups.new(name=person.bones[b])
        for i, x in rows:
            g.add([i], x, "REPLACE")
    if shapes:
        ob.shape_key_add(name="Basis")
        base = np.concatenate([p.base for p in parts])
        for key, d in shapes.items():
            if np.abs(d[base]).max() < 1e-5:
                continue
            s = ob.shape_key_add(name=key)
            s.data.foreach_set("co", z(v + d[base]).ravel())
    return ob


def skeleton(person):
    arm = bpy.data.armatures.new("Skeleton")
    ob = bpy.data.objects.new("Skeleton", arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for n in person.bones:
        h, t, parent = person.at[n]
        b = arm.edit_bones.new(n)
        b.head, b.tail = z(h[None])[0], z(t[None])[0]
        if (b.tail - b.head).length < 0.004:
            b.tail = b.head + Vector((0, 0, 0.02))
        if parent:
            b.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def shoes(person):
    """Everyday leather slip-ons, closed at the toe, with a plain stitched edge. A mesh of its own: they are put on and off."""
    parts, weights = [], []
    b = person.b
    k = b.scale
    v = b.v[:13380]
    for s in R.SIDES:
        idx = person.rig.index
        on = (person.rig.w[:13380][:, [idx["foot." + s], idx["toes." + s]]].sum(1) > 0.5) & (v[:, 1] < 0.085 * k)
        foot = v[on]
        heel, toe = b.heads["foot." + s], b.tails["toes." + s]
        way = toe - heel
        way[1] = 0
        way /= np.linalg.norm(way)
        side = np.cross([0, 1.0, 0], way)
        a = (foot - heel) @ way
        a0, a1 = a.min() - 0.004 * k, a.max() + 0.010 * k
        rows, ring = 26, 15
        outer, inner = np.zeros((rows, ring, 3)), None
        sole = np.zeros((rows, 2, 3))
        lines = []
        for i in range(rows):
            u = i / (rows - 1)
            at = a0 + (a1 - a0) * (0.5 - 0.5 * np.cos(np.pi * u))
            near = foot[np.abs((foot - heel) @ way - min(max(at, a.min() + 0.008 * k), a.max() - 0.012 * k)) < 0.012 * k]
            c = (near - heel) @ side
            lo, hi = c.min() - 0.0045 * k, c.max() + 0.0045 * k
            end = np.sqrt(np.clip(1 - np.clip((at - (a1 - 0.040 * k)) / (0.041 * k), 0, 1) ** 2.2, 0, 1)) * np.sqrt(np.clip(1 - np.clip(((a0 + 0.026 * k) - at) / (0.027 * k), 0, 1) ** 2.4, 0, 1))
            mid, half = (lo + hi) / 2, (hi - lo) / 2 * max(end, 0.03)
            tall = near[:, 1].max()
            t = (at - a0) / (a1 - a0)
            closed = S.smooth(0.50, 0.60, t)
            rim = (0.052 - 0.016 * S.smooth(0.0, 0.35, t)) * k * (0.55 + 0.45 * end)
            lift = 0.010 * k * S.smooth(0.86, 1.0, t) ** 2
            for j in range(ring):
                q = j / (ring - 1) * 2 - 1
                ang = q * np.pi / 2
                x = np.sin(ang)
                full = min(tall + 0.0045 * k, 0.050 * k) * (1 - 0.45 * S.smooth(0.75, 1.0, t)) * max(end, 0.12)
                y_closed = full * np.cos(ang) ** 0.62
                y_open = np.minimum(rim, rim * np.clip((1 - abs(q)) / 0.30, 0, 1) ** 0.5)
                y = y_closed * closed + y_open * (1 - closed)
                shape = x if closed > 0.5 else np.sign(x) * min(1.0, abs(x) ** 0.25 if abs(q) > 0.30 else 0.98)
                p = heel + way * at + side * (mid + half * (x * closed + shape * (1 - closed)))
                p[1] = 0.004 * k + lift + y
                outer[i, j] = p
            for j, q in enumerate((-1, 1)):
                p = heel + way * at + side * (mid + half * 1.05 * q)
                p[1] = lift
                sole[i, j] = p
        leather = np.array(LEATHER[person.name])
        # Faces over the opening are left out.
        ts = (np.array([a0 + (a1 - a0) * (0.5 - 0.5 * np.cos(np.pi * i / (rows - 1))) for i in range(rows)]) - a0) / (a1 - a0)
        uv = np.stack(np.meshgrid(np.arange(rows) * 0.05, np.arange(ring) * 0.05, indexing="ij"), 2)
        g = H.grid("leather", outer, uv)
        keep = [n for n, q in enumerate(g.f) if ts[q[0] // ring] > 0.50 or not (0.30 <= ((q[0] % ring) + 0.5) / (ring - 1) <= 0.70)]
        g.f, g.uv = [g.f[n] for n in keep], [g.uv[n] for n in keep]
        g.colour[:, :3] = leather * (0.92 + 0.10 * np.random.default_rng(1).random((len(g.v), 1)))
        bottom = H.grid("leather", np.stack([sole[:, 0], sole[:, 1]], 1), np.zeros((rows, 2, 2)))
        bottom.colour[:, :3] = leather * 0.55
        w1 = H.grid("leather", np.stack([outer[:, 0], sole[:, 0]], 1), np.zeros((rows, 2, 2)))
        w2 = H.grid("leather", np.stack([outer[:, -1], sole[:, 1]], 1), np.zeros((rows, 2, 2)))
        for w in (w1, w2):
            w.colour[:, :3] = leather * 0.62
        parts += [g, bottom, w1, w2]
        for x in (g, bottom, w1, w2):
            w = np.zeros((len(x.v), 96))
            t = (x.v - heel) @ way
            bend = S.smooth(-0.01, 0.03, t - (b.heads["toes." + s] - heel) @ way)
            w[:, person.column("foot." + s)] = 1 - bend
            w[:, person.column("toes." + s)] = bend
            weights.append(w)
    p = join("leather", parts)
    p.w, p.kind = np.concatenate(weights), "shoes"
    n = normals(p.v, np.array([(q + (q[-1],))[:4] for q in p.f]))
    p.n = n
    p.open = np.clip(0.55 + 6 * p.v[:, 1], 0.4, 1)
    # Leather carries its own colour, as hands do. Without this its green was overwritten with how open it lies to the
    # sky, and everybody who put shoes on for the road walked it in bright green ones.
    p.tone = p.colour[:, :3].copy()
    return p


def make(name, wear, pictures, out):
    """name: a person of people.py, or one of the seated stances."""
    t0 = time.time()
    MATERIALS.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    p = Person(name, wear)
    moves.extra_bones(p)
    p.skin()
    p.cloth()
    p.hair()
    moves.extra_parts(p)
    p.face_out()
    p.closeness()
    print(name, "shaded", round(time.time() - t0), flush=True)
    arm = skeleton(p)
    shapes = p.faces()
    groups = [("Face", [x for x in p.parts if x.kind == "face"], shapes), ("Lashes", [x for x in p.parts if x.kind == "lash"], shapes), ("Figure", [x for x in p.parts if x.kind not in ("face", "lash", "garment")], None)]
    if p.stance != "sister_sat":
        groups.append(("Shoes", [shoes(p)], None))
    if any(x.kind == "garment" for x in p.parts):
        groups.append(("Garment", [x for x in p.parts if x.kind == "garment"], None))
    objects = []
    for n, parts, s in groups:
        ob = build(p, parts, n, s)
        ob.parent = arm
        ob.modifiers.new("Skeleton", "ARMATURE").object = arm
        objects.append(ob)
        print("  ", n, len(ob.data.vertices), "vertices", sum(len(q.vertices) - 2 for q in ob.data.polygons), "triangles")
    # Person.gd looks for this place in every figure.
    neck = bpy.data.objects.new("Neck", None)
    neck.location = z(p.b.heads["neck"][None])[0]
    bpy.context.scene.collection.objects.link(neck)
    moves.author(p, arm)
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    source = out / "source"
    source.mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(source / (name + ".blend")), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out / (name + ".glb")), export_format="GLB", export_animations=True, export_animation_mode="ACTIONS", export_skins=True, export_morph=True,
                              export_morph_normal=True, export_morph_tangent=False, export_tangents=False, export_materials="EXPORT", export_image_format="NONE", export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_force_sampling=True, export_optimize_animation_size=True,
                              export_def_bones=False, export_rest_position_armature=True)
    print(name, "written", round(time.time() - t0), "s", round((out / (name + ".glb")).stat().st_size / 1e6, 2), "MB", flush=True)


if __name__ == "__main__":
    for who in sys.argv[4:]:
        make(who, sys.argv[1], sys.argv[2], sys.argv[3])
