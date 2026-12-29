"""Paints the skin of a head: colour, normals, and roughness/closeness. Nothing here is taken from a photograph.

All heads share MakeHuman's vertices, so one flat layout and one set of anatomical masks serve everybody. The masks
are read off MakeHuman's own shape targets: whatever a lip target moves is lip.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

import mh
from body import BASE, normals

SIZE = 1024
V0 = BASE.v / 10.0
EYE_L = V0[BASE.verts("helper-l-eye")].mean(0)
EYE_R = V0[BASE.verts("helper-r-eye")].mean(0)
MID = (EYE_L + EYE_R) / 2


def _part(names, power=1.0):
    m = np.zeros(len(V0))
    for n in names:
        i, w = mh.target(n)
        d = np.linalg.norm(w, axis=1)
        m[i] = np.maximum(m[i], d / d.max())
    return m ** power


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ the layout

def layout():
    """Flat places for the vertices of the head, the neck and the opening of the shirt: the face gets most of the picture."""
    p = V0
    centre = np.array([0.0, MID[2] - 0.085])
    around = np.arctan2(p[:, 0], p[:, 2] - centre[1])
    t = np.abs(around) / np.pi
    g = 0.80 * (1 - (1 - t) ** 1.75) + 0.20 * t
    u = 0.5 + 0.5 * np.sign(around) * g
    y = p[:, 1] - MID[1]
    v = np.interp(y, [-0.36, -0.20, -0.125, -0.075, -0.03, 0.035, 0.075, 0.135], [0.0, 0.10, 0.235, 0.46, 0.665, 0.86, 0.945, 1.0])
    # Seen from the side the underside of the chin and of the nose has no height; let depth open it up a little.
    v = v + 0.0
    return np.stack([u, v], 1)


UV = layout()


def head_faces(rig_w, index):
    """Quads of the head, neck and upper breast."""
    f = BASE.f[BASE.faces("body")]
    w = rig_w[:, [index["head"], index["neck"], index["eye.L"], index["eye.R"]]].sum(1)
    y = V0[:, 1] - MID[1]
    keep = (w[f].max(1) > 0.02) | ((y[f].min(1) > -0.36) & (np.abs(V0[f][:, :, 0]).max(1) < 0.16))
    # The arms begin outside; the inside of the mouth stays, it is seen when somebody speaks.
    keep &= np.abs(V0[f][:, :, 0]).max(1) < 0.20
    keep &= y[f].min(1) > -0.40
    return f[keep]


def corners(f):
    """UV for every corner, with the seam at the back of the head kept closed."""
    c = UV[f].copy()
    wide = c[:, :, 0].max(1) - c[:, :, 0].min(1) > 0.5
    low = c[wide, :, 0] < 0.5
    c[wide, :, 0] = np.where(low, c[wide, :, 0] + 1, c[wide, :, 0])
    return c


def raster(f, values, size=SIZE):
    """Spreads per-vertex values over the picture. Returns them and the covered part."""
    out = np.zeros((size, size, values.shape[1]), np.float32)
    hit = np.zeros((size, size), bool)
    # Folds and the inside of the mouth lie behind the face on the same spot of the picture: the outermost skin wins.
    far = np.hypot(V0[:, 0], V0[:, 2] - MID[2] + 0.085)
    near = np.full((size, size), -1.0, np.float32)
    c = corners(f)
    for q, uv in zip(f, c):
        for tri in ((0, 1, 2), (0, 2, 3)):
            for shift in ((0.0, -1.0) if uv[:, 0].max() > 1 else (0.0,)):
                p = uv[list(tri)] * size + np.array([shift * size, 0])
                x0, x1 = int(np.floor(p[:, 0].min())), int(np.ceil(p[:, 0].max()))
                y0, y1 = int(np.floor(p[:, 1].min())), int(np.ceil(p[:, 1].max()))
                x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, size - 1), min(y1, size - 1)
                if x1 < x0 or y1 < y0:
                    continue
                d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
                if abs(d) < 1e-9:
                    continue
                gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
                a = ((p[1, 1] - p[2, 1]) * (gx - p[2, 0]) + (p[2, 0] - p[1, 0]) * (gy - p[2, 1])) / d
                b = ((p[2, 1] - p[0, 1]) * (gx - p[2, 0]) + (p[0, 0] - p[2, 0]) * (gy - p[2, 1])) / d
                k = 1 - a - b
                m = (a > -0.02) & (b > -0.02) & (k > -0.02)
                r = a * far[q[tri[0]]] + b * far[q[tri[1]]] + k * far[q[tri[2]]]
                m &= r > near[y0:y1 + 1, x0:x1 + 1] + 1e-5
                if m.any():
                    v = values[q[list(tri)]]
                    near[gy[m].astype(int), gx[m].astype(int)] = r[m]
                    out[gy[m].astype(int), gx[m].astype(int)] = a[m][:, None] * v[0] + b[m][:, None] * v[1] + k[m][:, None] * v[2]
                    hit[gy[m].astype(int), gx[m].astype(int)] = True
    where = ndimage.distance_transform_edt(~hit, return_distances=False, return_indices=True)
    return out[where[0], where[1]], hit


# ------------------------------------------------------------------ noise

def _hash(i, seed):
    n = (i[..., 0] * 374761393 + i[..., 1] * 668265263 + i[..., 2] * 2147483647 + seed * 974711) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def noise(p, seed=0):
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                out = out + w * _hash(i + np.array([dx, dy, dz]), seed)
    return out * 2 - 1


def fbm(p, octaves=4, seed=0):
    out, a = 0, 0.5
    for o in range(octaves):
        out = out + a * noise(p * 2 ** o, seed + o * 17)
        a *= 0.5
    return out


# ------------------------------------------------------------------ one person's skin

LOOK = {
    # tone: skin in shade-free daylight, sRGB. worn: how far sun and work have darkened it.
    "mother": {"tone": (0.640, 0.440, 0.310), "lip": (0.500, 0.262, 0.225), "red": 0.75, "eye_dark": 0.62, "age": 0.30, "pores": 0.65, "beard": 0.0, "spots": 5, "brow": 0.9},
    "father": {"tone": (0.585, 0.388, 0.266), "lip": (0.430, 0.240, 0.200), "red": 0.85, "eye_dark": 0.80, "age": 0.52, "pores": 1.0, "beard": 0.80, "spots": 7, "brow": 1.0},
    "grandfather": {"tone": (0.585, 0.396, 0.282), "lip": (0.450, 0.270, 0.232), "red": 0.95, "eye_dark": 0.85, "age": 1.0, "pores": 0.9, "beard": 0.0, "spots": 26, "brow": 0.35},
    "sister": {"tone": (0.655, 0.448, 0.315), "lip": (0.560, 0.300, 0.258), "red": 0.95, "eye_dark": 0.30, "age": 0.0, "pores": 0.22, "beard": 0.0, "spots": 2, "brow": 0.75},
    "neighbour": {"tone": (0.612, 0.420, 0.300), "lip": (0.470, 0.255, 0.222), "red": 0.85, "eye_dark": 0.85, "age": 0.80, "pores": 0.8, "beard": 0.0, "spots": 16, "brow": 0.6},
    "reader": {"tone": (0.632, 0.436, 0.312), "lip": (0.455, 0.262, 0.222), "red": 0.80, "eye_dark": 0.70, "age": 0.66, "pores": 0.9, "beard": 0.35, "spots": 9, "brow": 0.85},
    "keeper": {"tone": (0.605, 0.412, 0.288), "lip": (0.470, 0.262, 0.216), "red": 1.0, "eye_dark": 0.70, "age": 0.50, "pores": 1.0, "beard": 0.55, "spots": 8, "brow": 0.9},
    "lampman": {"tone": (0.520, 0.338, 0.226), "lip": (0.410, 0.232, 0.188), "red": 0.70, "eye_dark": 0.55, "age": 0.16, "pores": 0.8, "beard": 0.60, "spots": 4, "brow": 0.9},
    "baldev": {"tone": (0.595, 0.398, 0.276), "lip": (0.440, 0.255, 0.212), "red": 0.90, "eye_dark": 0.80, "age": 0.72, "pores": 1.0, "beard": 0.30, "spots": 14, "brow": 0.8},
    "runner": {"tone": (0.628, 0.426, 0.298), "lip": (0.500, 0.280, 0.232), "red": 0.85, "eye_dark": 0.42, "age": 0.05, "pores": 0.7, "beard": 0.14, "spots": 5, "brow": 1.0},
    "dyer": {"tone": (0.548, 0.362, 0.252), "lip": (0.420, 0.245, 0.206), "red": 0.75, "eye_dark": 0.85, "age": 0.68, "pores": 0.95, "beard": 0.40, "spots": 12, "brow": 0.8},
    "carter": {"tone": (0.482, 0.304, 0.204), "lip": (0.380, 0.220, 0.184), "red": 0.85, "eye_dark": 0.80, "age": 0.88, "pores": 1.0, "beard": 0.55, "spots": 20, "brow": 0.6},
    "sakina": {"tone": (0.662, 0.458, 0.322), "lip": (0.520, 0.278, 0.236), "red": 0.75, "eye_dark": 0.62, "age": 0.18, "pores": 0.55, "beard": 0.0, "spots": 4, "brow": 0.85},
    "shanti": {"tone": (0.575, 0.382, 0.262), "lip": (0.470, 0.252, 0.208), "red": 0.70, "eye_dark": 0.45, "age": 0.06, "pores": 0.5, "beard": 0.0, "spots": 3, "brow": 0.95},
    "bimla": {"tone": (0.635, 0.438, 0.312), "lip": (0.480, 0.268, 0.230), "red": 0.90, "eye_dark": 0.85, "age": 0.46, "pores": 0.75, "beard": 0.0, "spots": 9, "brow": 0.8},
    "naseem": {"tone": (0.590, 0.396, 0.278), "lip": (0.455, 0.256, 0.216), "red": 0.85, "eye_dark": 0.80, "age": 0.66, "pores": 0.8, "beard": 0.0, "spots": 14, "brow": 0.65},
    "leela": {"tone": (0.535, 0.348, 0.236), "lip": (0.455, 0.240, 0.196), "red": 0.65, "eye_dark": 0.40, "age": 0.03, "pores": 0.45, "beard": 0.0, "spots": 4, "brow": 0.95},
    "devki": {"tone": (0.570, 0.384, 0.274), "lip": (0.430, 0.256, 0.220), "red": 0.90, "eye_dark": 0.90, "age": 0.96, "pores": 0.85, "beard": 0.0, "spots": 24, "brow": 0.45},
    "masi": {"tone": (0.612, 0.412, 0.288), "lip": (0.500, 0.272, 0.224), "red": 0.90, "eye_dark": 0.55, "age": 0.28, "pores": 0.55, "beard": 0.0, "spots": 9, "brow": 0.9},
    "farida": {"tone": (0.655, 0.452, 0.322), "lip": (0.520, 0.278, 0.232), "red": 0.85, "eye_dark": 0.40, "age": 0.05, "pores": 0.45, "beard": 0.0, "spots": 7, "brow": 0.9},
    "noor": {"tone": (0.645, 0.440, 0.308), "lip": (0.540, 0.292, 0.246), "red": 0.90, "eye_dark": 0.28, "age": 0.0, "pores": 0.25, "beard": 0.0, "spots": 6, "brow": 0.8},
}

# The hair that grows on a face, single hairs drawn on the skin: its colour, and how the brows lie.
# Brows: [hairs, thickness, their length, how unruly, how dark, height in metres, how much the inner end is lifted, arch, reach outward].
BROWS = {
    "mother": (460, 0.76, 0.82, 0.0, 0.58, 0.0012, 0.0004, 1.0, 1.00), "father": (470, 1.18, 1.02, 0.05, 0.72, 0.0000, 0.0004, 0.7, 1.04),
    "grandfather": (230, 1.15, 1.10, 0.30, 0.62, 0.0008, 0.0022, 0.8, 1.00), "sister": (420, 0.62, 0.66, 0.0, 0.42, 0.0020, 0.0008, 1.0, 0.94),
    "neighbour": (240, 0.70, 0.84, 0.08, 0.50, 0.0018, 0.0014, 1.3, 0.96), "reader": (330, 0.92, 0.96, 0.12, 0.58, 0.0012, 0.0024, 0.9, 1.00),
    "keeper": (460, 1.25, 1.05, 0.15, 0.68, 0.0012, 0.0012, 1.1, 1.04), "lampman": (420, 1.00, 0.95, 0.05, 0.74, 0.0002, 0.0008, 0.5, 1.02),
    "baldev": (380, 1.25, 1.12, 0.22, 0.60, 0.0004, 0.0014, 0.6, 1.02), "runner": (480, 1.05, 0.92, 0.05, 0.74, 0.0004, 0.0004, 0.5, 1.02),
    "dyer": (300, 0.95, 1.00, 0.15, 0.56, 0.0008, 0.0026, 0.7, 1.00), "carter": (270, 1.10, 1.10, 0.28, 0.56, 0.0000, 0.0012, 0.6, 1.00),
    "sakina": (340, 0.80, 0.86, 0.0, 0.62, 0.0018, 0.0020, 0.9, 0.98), "shanti": (380, 0.72, 0.82, 0.0, 0.72, 0.0014, 0.0004, 1.3, 1.02),
    "bimla": (330, 0.80, 0.90, 0.04, 0.60, 0.0014, 0.0020, 1.0, 0.98), "naseem": (260, 0.76, 0.90, 0.08, 0.50, 0.0016, 0.0024, 0.8, 0.96),
    "leela": (420, 0.86, 0.86, 0.0, 0.74, 0.0008, 0.0002, 0.7, 1.04), "devki": (170, 0.66, 0.90, 0.20, 0.42, 0.0020, 0.0024, 1.0, 0.92),
    "masi": (430, 0.80, 0.84, 0.0, 0.58, 0.0014, 0.0012, 1.0, 1.00), "farida": (420, 0.78, 0.84, 0.0, 0.62, 0.0010, 0.0010, 0.9, 1.00),
    "noor": (340, 0.66, 0.74, 0.0, 0.56, 0.0018, 0.0012, 0.9, 0.96),
}
ON_FACE = {"mother": (0.052, 0.036, 0.030), "father": (0.055, 0.040, 0.034), "grandfather": (0.66, 0.63, 0.59), "sister": (0.075, 0.048, 0.036), "neighbour": (0.17, 0.145, 0.13), "reader": (0.16, 0.14, 0.13),
           "keeper": (0.075, 0.056, 0.048), "lampman": (0.045, 0.032, 0.027), "baldev": (0.34, 0.31, 0.29), "runner": (0.050, 0.035, 0.029), "dyer": (0.27, 0.25, 0.23), "carter": (0.52, 0.49, 0.46),
           "sakina": (0.060, 0.041, 0.033), "shanti": (0.044, 0.031, 0.026), "bimla": (0.085, 0.063, 0.053), "naseem": (0.21, 0.185, 0.165), "leela": (0.042, 0.030, 0.025), "devki": (0.60, 0.58, 0.55), "masi": (0.062, 0.043, 0.036), "farida": (0.046, 0.032, 0.027), "noor": (0.062, 0.041, 0.031)}

# What a man lets grow. A name that is not here combs the hair back from the brow.
GROWS = {"father": "moustache", "grandfather": "beard", "reader": "moustache", "keeper": "moustache", "lampman": "stubble", "baldev": "moustache beard", "runner": "stubble", "dyer": "moustache", "carter": "moustache stubble"}

MASKS = {
    "lips": ["mouth/mouth-lowerlip-volume-incr", "mouth/mouth-upperlip-volume-incr"],
    "nose": ["nose/nose-volume-incr", "nose/nose-point-width-incr"],
    "bag": ["eyes/l-eye-bag-incr", "eyes/r-eye-bag-incr"],
    "cheek": ["cheek/l-cheek-volume-incr", "cheek/r-cheek-volume-incr"],
    "bone": ["cheek/l-cheek-bones-incr", "cheek/r-cheek-bones-incr"],
    "ear": ["ears/l-ear-scale-incr", "ears/r-ear-scale-incr"],
    "lid": ["expression/units/caucasian/eye-left-closure", "expression/units/caucasian/eye-right-closure"],
}


def _line(q, points, width, uneven=0.0, seed=0):
    """How close q (x, y in face coordinates, metres) lies to a curve; its ends fade away."""
    pts = np.array(points, float)
    t = np.linspace(0, 1, 60)
    s = np.linspace(0, 1, len(pts))
    if len(pts) >= 3:
        from scipy.interpolate import CubicSpline
        c = CubicSpline(s, pts)(t)
    else:
        c = np.stack([np.interp(t, s, pts[:, k]) for k in range(2)], 1)
    d, i = cKDTree(c).query(q)
    fade = np.sin(np.pi * np.clip(t[i], 0, 1)) ** 0.5
    return np.exp(-(d / width) ** 2) * fade


def paint(name, body, folder):
    look = LOOK[name]
    flat_v, faces = body.flat, head_faces(body.rig.w, body.rig.index)
    rng = np.random.default_rng(abs(hash(name)) % 2 ** 31 if False else sum(map(ord, name)) * 7919)
    n = normals(flat_v, BASE.f[BASE.faces("body")])
    mask = np.stack([_part(v) for v in MASKS.values()], 1)
    laid, hit = raster(faces, np.concatenate([V0 - MID, flat_v, n, mask], 1))
    q, p, nn = laid[..., :3], laid[..., 3:6], laid[..., 6:9]
    m = {k: laid[..., 9 + i] for i, k in enumerate(MASKS)}
    x, y, z = np.abs(q[..., 0]), q[..., 1], q[..., 2]
    sx = q[..., 0]
    ex = EYE_L[0]
    face2 = np.stack([sx, y], -1).reshape(-1, 2)
    age = look["age"]

    # --- colour
    tone = np.array(look["tone"])
    c = np.ones((SIZE, SIZE, 3)) * tone
    big, mid, fine = fbm(p * 22, 3, 3), fbm(p * 95, 3, 11), fbm(p * 420, 2, 23)
    c *= (1 + 0.075 * big + 0.050 * mid + 0.030 * fine)[..., None]
    # Blood near the surface: cheeks, nose, ears, chin, the rims of the lids.
    chin = np.exp(-((x / 0.017) ** 2 + ((y + 0.100) / 0.014) ** 2)) * (z > 0)
    front = smooth(-0.03, 0.02, z)
    red = 0.60 * smooth(0.10, 0.8, m["cheek"]) * front + 0.50 * smooth(0.0, 1.0, m["nose"]) + 0.55 * smooth(0.35, 0.95, m["ear"]) + 0.35 * chin
    red = np.clip(red * (1 + 0.35 * mid), 0, 1) * look["red"]
    c = c * (1 - red[..., None] * np.array([0.02, 0.17, 0.16]))
    # Darker where South Asian skin commonly is: round the eyes, at the hairline, round the mouth, on the neck.
    round_eye = np.exp(-(((x - ex) / 0.026) ** 2 + ((y + 0.003) / 0.019) ** 2)) * front
    under = np.exp(-(((x - ex + 0.003) / 0.020) ** 2 + ((y + 0.017) / 0.0085) ** 2)) * front
    inner = np.exp(-(((x - ex + 0.020) / 0.009) ** 2 + ((y + 0.002) / 0.012) ** 2)) * front
    shade = look["eye_dark"] * (0.30 * round_eye + 0.24 * under + 0.24 * inner)
    shade += 0.10 * np.exp(-(((x) / 0.030) ** 2 + ((y + 0.068) / 0.022) ** 2)) * front
    shade += 0.13 * smooth(0.050, 0.085, y) + 0.12 * smooth(-0.115, -0.150, y)
    shade += 0.16 * smooth(0.0, 0.7, m["lid"]) * look["eye_dark"] * front
    c = c * (1 - np.clip(shade, 0, 0.6)[..., None] * np.array([0.78, 0.98, 1.0]))
    # The forehead, the bridge and the cheekbones have had the sun.
    sun = 0.5 * smooth(0.3, 0.9, m["bone"]) + 0.5 * np.exp(-((x / 0.05) ** 2 + ((y - 0.045) / 0.02) ** 2)) * front
    c = c * (1 - 0.06 * sun[..., None] * np.array([0.8, 1.0, 1.1]))
    # Lips, darker at their edge than within.
    lips = smooth(0.15, 0.42, m["lips"]) * front * smooth(0.030, 0.022, x)
    rim = lips * (1 - smooth(0.40, 0.75, m["lips"]))
    lip = np.array(look["lip"]) * (1 + 0.10 * mid[..., None])
    c = c * (1 - 0.62 * lips[..., None]) + lip * 0.62 * lips[..., None]
    c = c * (1 - 0.15 * rim[..., None])
    # Moles, sun spots.
    covered = np.argwhere(hit & (y > -0.12) & (z > -0.02))
    for k in range(look["spots"]):
        at = covered[rng.integers(len(covered))]
        d = np.linalg.norm(p - p[at[0], at[1]], axis=-1)
        old = age > 0.6 and k % 3
        r = rng.uniform(0.0016, 0.0042) if old else rng.uniform(0.0006, 0.0012)
        s = np.exp(-(d / r) ** 4) * (rng.uniform(0.10, 0.22) if old else rng.uniform(0.35, 0.62))
        c = c * (1 - s[..., None] * np.array([0.75, 0.95, 1.0]))

    # --- height, in metres
    h = np.zeros((SIZE, SIZE))
    points = p[hit][rng.choice(hit.sum(), 26000, replace=False)]
    d1 = cKDTree(points).query(p.reshape(-1, 3), distance_upper_bound=0.0022)[0].reshape(SIZE, SIZE)
    d1 = np.where(np.isfinite(d1), d1, 0.0022)
    pore = np.exp(-(d1 / 0.00034) ** 2)
    where = (0.35 + 0.9 * smooth(0.05, 0.6, m["nose"]) + 0.65 * smooth(0.1, 0.8, m["cheek"]) * smooth(0.05, 0.02, x)) * front * (1 - lips)
    h -= pore * where * 0.00015 * look["pores"]
    h += fbm(p * 900, 2, 5) * 0.000045 * (0.5 + look["pores"]) * (1 - lips)
    h += fbm(p * 260, 3, 9) * 0.000085 * (0.35 + 0.9 * age)
    # Fine lines across the lips.
    h += lips * np.sin(sx * 5200 + 2.2 * noise(p * 300, 2)) * 0.000045
    lines = np.zeros((SIZE, SIZE))

    def crease(points, width, deep):
        nonlocal lines
        lines += _line(face2, points, width).reshape(SIZE, SIZE) * deep * front

    for s in (-1, 1):
        o = s * ex
        crease([(o - s * 0.021, -0.008), (o - s * 0.008, -0.0165), (o + s * 0.010, -0.0155)], 0.0011, 0.30 + 0.5 * age)
        crease([(s * 0.0165, -0.040), (s * 0.0255, -0.054), (s * 0.0305, -0.071)], 0.0019, 0.10 + 0.75 * age)
        if age > 0.2:
            for k, a in enumerate((0.20, -0.10, -0.42)):
                crease([(o + s * 0.019, 0.001 - 0.0035 * k), (o + s * 0.027, 0.002 - 0.004 * k + a * 0.006), (o + s * 0.036, 0.004 - 0.005 * k + a * 0.014)], 0.0008, 0.75 * age)
            crease([(s * 0.0065, 0.012), (s * 0.0060, 0.022), (s * 0.0072, 0.030)], 0.0010, 0.55 * age)
        if age > 0.6:
            crease([(o - s * 0.018, -0.017), (o - s * 0.002, -0.0245), (o + s * 0.017, -0.0205)], 0.0013, 0.5 * age)
            crease([(s * 0.0290, -0.075), (s * 0.0300, -0.086), (s * 0.0270, -0.096)], 0.0015, 0.5 * age)
            crease([(o + s * 0.016, -0.028), (o + s * 0.019, -0.043), (o + s * 0.014, -0.058)], 0.0013, 0.35 * age)
    if age > 0.2:
        for k, (yy, w) in enumerate(((0.036, 1.0), (0.046, 0.85), (0.056, 0.7), (0.065, 0.45))):
            wob = rng.uniform(-0.0018, 0.0018, 4)
            crease([(-0.040, yy - 0.001 + wob[0]), (-0.016, yy + 0.0022 + wob[1]), (0.014, yy + 0.0014 + wob[2]), (0.040, yy - 0.002 + wob[3])], 0.0011, 0.80 * age * w)
        for yy in (-0.150, -0.166):
            crease([(-0.045, yy + 0.008), (0.0, yy - 0.004), (0.045, yy + 0.008)], 0.0012, 0.55 * age)
    lines *= 1 + 0.5 * mid
    h -= lines * 0.00042
    c = c * (1 - np.clip(lines, 0, 1)[..., None] * np.array([0.14, 0.20, 0.21]))
    if look["beard"] > 0:
        area = smooth(-0.047, -0.058, y - 0.35 * np.maximum(x - 0.030, 0)) * smooth(-0.150, -0.118, y) * smooth(-0.045, -0.015, z) * (1 - lips)
        area = np.maximum(area, np.exp(-((y + 0.047) / 0.0085) ** 2) * smooth(0.036, 0.024, x) * front * (1 - lips))
        area *= 1 - 0.75 * np.exp(-(((x - 0.036) / 0.012) ** 2 + ((y + 0.052) / 0.012) ** 2))
        stub = points[rng.choice(len(points), 15000, replace=False)] + rng.normal(0, 0.0004, (15000, 3))
        d2 = cKDTree(stub).query(p.reshape(-1, 3), distance_upper_bound=0.002)[0].reshape(SIZE, SIZE)
        dots = np.exp(-(np.where(np.isfinite(d2), d2, 0.002) / 0.00026) ** 2)
        s = area * look["beard"]
        c = c * (1 - s[..., None] * np.array([0.22, 0.17, 0.12]))
        c = c * (1 - (s * dots * 0.55)[..., None])
        h += dots * s * 0.00005
    # Hair that grows out of the skin, one by one.
    import head as H
    h_ = H.Head(body, seed=sum(map(ord, name)))
    way_down = lambda q: (0.0, -1.0, -0.15)
    way_out = lambda q: (np.sign(q[0]) * (0.45 + 26 * abs(q[0])), -0.6 - 9 * abs(q[0]), 0)
    hair = ON_FACE[name]
    count, thick, long, wild, dark, high, lift, arch, reach = BROWS[name]
    sets = H.brow_hairs(h_, count, thick, long, wild, dark, high, lift, arch, reach)
    grows = GROWS.get(name, "")
    if grows == "":
        sets += H.baby_hairs(h_, 750, 0.55 if age > 0.5 else 0.75)
    else:
        sets += H.region_hairs(h_, "sides", 700, way_down, 0.0055, 0.34, 0.14)
    if name in ("lampman", "runner"):
        steps = np.array(H.CROP_AZ[:8]) / H.CROP_AZ[7]
        sets += H.baby_hairs(h_, 700, 0.6, (steps, H.CROP_AZ[:8], H.CROP_EL[:8]))
    if "moustache" in grows:
        sets += H.region_hairs(h_, "moustache", 640, way_out, 0.008, 0.62, 0.12)
    if "beard" in grows:
        sets += H.region_hairs(h_, "beard", 1500, way_down, 0.010, 0.7)
    drawn = H.strokes(h_, sets, SIZE)
    # Under the hairs of a brow the skin itself is darker, and that is what is left of it across a courtyard.
    bx = (x - ex + 0.0225) / (0.0485 * reach)
    line = H.brow_line(x - ex, high, lift, arch)
    half = 0.0027 * thick * np.interp(bx, [0, 0.12, 0.55, 1.0], [0.75, 1.0, 0.85, 0.25])
    bed = np.exp(-((y - line) / np.maximum(half, 1e-4)) ** 2) * smooth(-0.10, 0.14, bx) * smooth(1.04, 0.72, bx) * front
    c = c * (1 - (0.42 * dark * bed)[..., None]) + np.array(hair) * (0.42 * dark * bed)[..., None]
    soft = ndimage.gaussian_filter(drawn, 1.6)
    c = c * (1 - 0.30 * soft[..., None])
    c = c * (1 - drawn[..., None]) + np.array(hair) * drawn[..., None]
    h += drawn * 0.00006

    # --- normals from height
    du = np.stack([np.gradient(p[..., k], axis=1) for k in range(3)], -1)
    dv = np.stack([np.gradient(p[..., k], axis=0) for k in range(3)], -1)
    lu, lv = np.linalg.norm(du, axis=-1), np.linalg.norm(dv, axis=-1)
    gu = np.gradient(h, axis=1) / np.clip(lu, 8e-5, None)
    gv = np.gradient(h, axis=0) / np.clip(lv, 8e-5, None)
    nm = np.stack([-gu, -gv, np.ones_like(h)], -1)
    nm /= np.linalg.norm(nm, axis=-1, keepdims=True)

    # --- roughness and how thin the flesh is
    oily = 0.55 * smooth(0.1, 0.8, m["nose"]) + 0.45 * np.exp(-((x / 0.030) ** 2 + ((y - 0.045) / 0.022) ** 2)) * front
    rough = 0.60 - 0.13 * oily - 0.13 * lips + 0.05 * age + 0.05 * mid + 0.05 * pore * where
    thin = np.clip(0.95 * smooth(0.15, 0.7, m["ear"]) + 0.55 * smooth(0.5, 1.0, m["nose"]) + 0.5 * lips + 0.35 * smooth(0.2, 0.8, m["lid"]), 0, 1)
    rough_map = np.stack([np.ones_like(rough), np.clip(rough, 0.25, 0.9), thin], -1)

    def save(a, kind):
        a = ndimage.gaussian_filter(a, (0.0, 0.0, 0)) if False else a
        im = Image.fromarray((np.clip(a, 0, 1)[::-1] * 255 + 0.5).astype(np.uint8))
        im.save(Path(folder) / ("%s_skin%s.png" % (name, kind)))

    save(c, "")
    save(nm * 0.5 + 0.5, "_normal")
    save(rough_map, "_orm")
    return c


if __name__ == "__main__":
    from body import Body
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for who in sys.argv[2:]:
        b = Body(who)
        paint(who, b, out)
        print(who, "painted", flush=True)
