"""Models the animals of the lanes and writes them to assets/meshes/animals/*.glb.

    pip install numpy scipy scikit-image trimesh fast-simplification
    python tools/make_animals.py [names...]

Each animal is a list of rounded limbs that melt into each other (a signed distance field), cut out of
space with marching cubes and thinned to a few thousand triangles. x is forward, y up, metres.
COLOR_0 holds the coat, as linear light. TEXCOORD_0.x says how far a point goes along when the head
nods, .y when the tail swings; COLOR_0's alpha how much it breathes. See shaders/beast.gdshader.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh
from skimage import measure

OUT = Path(__file__).resolve().parent.parent / "assets" / "meshes" / "animals"


class Beast:
    def __init__(self):
        self.parts = []

    def limb(self, path, radii, color, k=0.03, flat=(1, 1, 1), head=0.0, tail=0.0, breath=0.0, both=False):
        """A limb through `path`; `both` makes its mirror image at -z as well; `flat` squeezes it."""
        for side in ((1, -1) if both else (1,)):
            pts = [np.array([p[0], p[1], p[2] * side], float) for p in path]
            for i in range(max(len(pts) - 1, 1)):
                a, b = pts[i], pts[min(i + 1, len(pts) - 1)]
                ra, rb = radii[i], radii[min(i + 1, len(radii) - 1)]
                n = max(len(pts) - 1, 1)
                self.parts.append(dict(a=a, b=b, ra=ra, rb=rb, c=np.array(color, float), k=k, f=np.array(flat, float),
                                       head=head, tail=(tail * i / n, tail * (i + 1) / n), breath=breath))
        return self

    def field(self, p, want=False):
        d = np.full(len(p), 1e3)
        seen = []
        for q in self.parts:
            f = q["f"]
            a, b, x = q["a"] / f, q["b"] / f, p / f
            ab = b - a
            t = np.clip(((x - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
            e = (np.linalg.norm(x - a - t[:, None] * ab, axis=1) - (q["ra"] + (q["rb"] - q["ra"]) * t)) * f.min()
            h = np.maximum(q["k"] - np.abs(d - e), 0) / q["k"]
            d = np.minimum(d, e) - h * h * q["k"] * 0.25
            if want:
                seen.append((e, t))
        return (d, seen) if want else d

    def mesh(self, cell, triangles, paint=None):
        r = max(max(q["ra"], q["rb"]) for q in self.parts)
        ends = np.array([q[e] for q in self.parts for e in "ab"])
        size = np.array([max(q["ra"], q["rb"]) for q in self.parts for _ in "ab"])[:, None]
        low, high = (ends - size * 1.3).min(0) - 3 * cell, (ends + size * 1.3).max(0) + 3 * cell
        shape = np.ceil((high - low) / cell).astype(int) + 1
        axes = [low[i] + np.arange(shape[i]) * cell for i in range(3)]
        vol = np.empty(shape, np.float32)
        for i, x in enumerate(axes[0]):
            yy, zz = np.meshgrid(axes[1], axes[2], indexing="ij")
            vol[i] = self.field(np.stack([np.full(yy.size, x), yy.ravel(), zz.ravel()], 1)).reshape(yy.shape)
        v, f, _, _ = measure.marching_cubes(vol, 0.0, spacing=(cell,) * 3)
        m = trimesh.Trimesh(v + low, f, process=True)
        if m.volume < 0:
            m.invert()
        if len(m.faces) > triangles:
            m = m.simplify_quadric_decimation(face_count=triangles)
        v = np.asarray(m.vertices)
        d, seen = self.field(v, True)
        w = np.zeros(len(v))
        rgb, moves, breath = np.zeros((len(v), 3)), np.zeros((len(v), 2)), np.zeros(len(v))
        for q, (e, t) in zip(self.parts, seen):
            u = np.exp(-np.maximum(e - d, 0) / (0.16 * q["k"] + 0.0015))
            w += u
            rgb += u[:, None] * q["c"]
            moves[:, 0] += u * q["head"]
            moves[:, 1] += u * (q["tail"][0] + (q["tail"][1] - q["tail"][0]) * t)
            breath += u * q["breath"]
        rgb, moves, breath = rgb / w[:, None], moves / w[:, None], breath / w
        # True normals, from the shape itself and not from its thinned-out triangles.
        eps = cell * 0.7
        n = np.stack([self.field(v + np.eye(3)[i] * eps) - self.field(v - np.eye(3)[i] * eps) for i in range(3)], 1)
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        if paint is not None:
            rgb = paint(v, n, rgb)
        return v, np.asarray(m.faces), n, np.clip(rgb, 0, 1), moves, np.clip(breath, 0, 1)


def noise(v, scale, seed):
    """Soft blotches, -1..1."""
    rng = np.random.default_rng(seed)
    out = np.zeros(len(v))
    for i in range(7):
        way = rng.normal(size=3) / scale
        out += np.sin(v @ way * 2.2 + rng.uniform(0, 6.28))
    return np.tanh(out / 2.2)


def write(name, made):
    v, f, n, rgb, moves, breath = made
    m = trimesh.Trimesh(v, f, vertex_normals=n, process=False)
    rgba = np.concatenate([rgb, breath[:, None]], 1)
    m.visual = trimesh.visual.TextureVisuals(uv=np.stack([moves[:, 0], 1 - moves[:, 1]], 1),
                                             material=trimesh.visual.material.PBRMaterial(name=name))
    m.visual.vertex_attributes["color"] = (rgba * 255 + 0.5).astype(np.uint8)
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / (name + ".glb")).write_bytes(trimesh.exchange.gltf.export_glb(m, include_normals=True))
    print("%-16s %6d vertices %6d triangles %5.0f kB  %s" % (name, len(v), len(f), (OUT / (name + ".glb")).stat().st_size / 1024, np.round(np.ptp(v, 0), 2)))


# ---------------------------------------------------------------- cattle

HOOF, HORN = (0.035, 0.030, 0.027), (0.075, 0.066, 0.058)


def bullock(pose):
    b = Beast()
    coat, dun, dark, pink = (0.56, 0.52, 0.45), (0.40, 0.37, 0.32), (0.045, 0.040, 0.036), (0.22, 0.14, 0.12)
    y = -0.60 if pose == "lying" else 0.0
    at = lambda *p: (p[0], p[1] + y, p[2])
    b.limb([at(-.58, 1.00, 0), at(-.10, .97, 0), at(.36, 1.00, 0)], [.285, .305, .30], coat, .10, (1, 1, .88), breath=.8)
    b.limb([at(-.34, .86, 0), at(.24, .85, 0)], [.27, .27], coat, .12, (1, 1, .95), breath=1)
    b.limb([at(-.70, 1.06, 0)], [.235], coat, .10, (1, 1, .92))
    b.limb([at(-.62, 1.22, .13)], [.055], coat, .10, both=True)
    b.limb([at(-.78, 1.20, 0), at(-.10, 1.245, 0), at(.30, 1.25, 0)], [.045, .04, .05], coat, .12)
    b.limb([at(.36, 1.30, 0), at(.29, 1.44, 0)], [.15, .085], dun, .10, (1, 1, .75))
    if pose == "eating":
        neck = [at(.46, 1.10, 0), at(.78, .92, 0), at(.96, .70, 0)]
        hx, hy, turn = .96, .70, -1.25
    else:
        neck = [at(.46, 1.12, 0), at(.70, 1.20, 0), at(.89, 1.32, 0)]
        hx, hy, turn = .89, 1.32 + y, -.62 if pose == "standing" else -.45
    b.limb(neck, [.205, .155, .115], dun, .09, (1, 1, .72), head=.45)
    if pose == "eating":
        b.limb([at(.50, .86, 0), at(.76, .74, 0), at(.90, .62, 0)], [.10, .075, .04], coat, .07, (1, 1, .32), head=.4)
    else:
        b.limb([at(.42, .80, 0), at(.62, .86, 0), at(.84, 1.14, 0)], [.10, .10, .045], coat, .07, (1, 1, .30), head=.3)
    c, s = np.cos(turn), np.sin(turn)
    # The head, seen from its poll: u towards the muzzle, w up out of the forehead.
    h = lambda u, w, z=0: (hx + u * c - w * s, hy + u * s + w * c, z)
    b.limb([h(.0, .01), h(.17, .025), h(.36, .0)], [.112, .092, .064], coat, .05, (1, 1, .86), head=1)
    b.limb([h(.05, -.07), h(.32, -.055)], [.082, .048], coat, .05, (1, 1, .74), head=1)
    b.limb([h(.385, -.018), h(.41, -.03)], [.068, .060], dark, .03, (1, 1, 1.05), head=1)
    b.limb([h(.425, .008, .030)], [.013], (.008, .007, .006), .008, head=1, both=True)
    b.limb([h(.135, .050, .083)], [.021], (.006, .005, .004), .010, head=1, both=True)
    b.limb([h(.120, .078, .072), h(.17, .074, .070)], [.018, .012], dun, .03, head=1, both=True)
    b.limb([h(-.005, .045, .10), h(-.045, .015, .20), h(-.05, -.03, .285)], [.032, .046, .016], coat, .03, (1, .62, 1), head=1, both=True)
    b.limb([h(-.03, .035, .15), h(-.05, .00, .235)], [.025, .020], pink, .015, (1, .5, 1), head=1, both=True)
    b.limb([h(-.03, .085, .058), h(-.05, .17, .135), h(.00, .30, .175), h(.10, .41, .150)], [.036, .030, .022, .008], HORN, .018, head=1, both=True)
    if pose == "lying":
        b.limb([(.36, .34, .17), (.60, .16, .24), (.42, .06, .27), (.28, .05, .26)], [.13, .062, .046, .045], coat, .05, both=True)
        b.limb([(.27, .045, .26)], [.050], HOOF, .02, both=True)
        b.limb([(-.52, .36, .20), (-.22, .20, .34), (-.52, .08, .38), (-.30, .055, .42)], [.19, .115, .050, .044], coat, .06, both=True)
        b.limb([(-.27, .05, .425)], [.050], HOOF, .02, both=True)
    else:
        for x, z in ((.34, .165),):
            b.limb([(x + .02, 1.02, z), (x - .02, .68, z + .01), (x + .01, .40, z)], [.145, .088, .058], coat, .07, both=True)
            b.limb([(x + .01, .40, z), (x, .20, z), (x + .01, .10, z)], [.056, .038, .044], coat, .03, both=True)
            b.limb([(x + .025, .035, z)], [.050], HOOF, .025, (1.1, .9, 1), both=True)
        b.limb([(-.60, 1.02, .15), (-.52, .72, .175), (-.70, .46, .165)], [.185, .115, .056], coat, .08, both=True)
        b.limb([(-.70, .46, .165), (-.655, .22, .165), (-.645, .10, .165)], [.055, .038, .044], coat, .03, both=True)
        b.limb([(-.625, .035, .165)], [.050], HOOF, .025, (1.1, .9, 1), both=True)
    if pose == "lying":
        b.limb([(-.90, .52, 0), (-.99, .30, .06), (-1.02, .08, .14), (-.92, .04, .26)], [.034, .022, .018, .015], dun, .03, tail=.4)
        b.limb([(-.92, .04, .26), (-.80, .035, .32)], [.032, .010], dark, .02, tail=.5)
    else:
        b.limb([(-.89, 1.16, 0), (-.965, .98, 0), (-.96, .56, 0)], [.036, .022, .014], dun, .03, tail=.8)
        b.limb([(-.96, .56, 0), (-.955, .40, 0), (-.95, .28, 0)], [.016, .038, .010], dark, .02, tail=1.0)

    def paint(v, n, rgb):
        # Darker on the shoulders, dusty about the knees, ribs showing faintly.
        rgb = rgb * (1 + .10 * noise(v, .25, 3))[:, None]
        ribs = np.exp(-((v[:, 0] + .05) / .32) ** 2) * np.exp(-((v[:, 1] - 1.0 - y) / .2) ** 2) * (np.abs(n[:, 2]) > .5)
        rgb = rgb * (1 - .07 * ribs * (np.sin(v[:, 0] * 62 + v[:, 1] * 9) > .2))[:, None]
        low = np.clip(1 - v[:, 1] / .5, 0, 1)[:, None] * .35
        return rgb * (1 - low) + np.array((.34, .25, .16)) * low * (rgb.mean(1, keepdims=True) > .1) + rgb * low * (rgb.mean(1, keepdims=True) <= .1)
    return b.mesh(.0125, 11000, paint)


def goat():
    b = Beast()
    coat, dark, white = (.100, .050, .026), (.022, .017, .014), (.50, .46, .39)
    b.limb([(-.24, .50, 0), (.02, .49, 0), (.22, .51, 0)], [.130, .140, .125], coat, .05, (1, 1, .86), breath=.8)
    b.limb([(-.16, .44, 0), (.12, .43, 0)], [.125, .118], coat, .05, breath=1)
    b.limb([(-.31, .53, 0)], [.110], coat, .05, (1, 1, .88))
    b.limb([(-.36, .615, 0), (.24, .62, 0)], [.022, .026], dark, .05)
    b.limb([(.24, .55, 0), (.36, .67, 0), (.42, .755, 0)], [.100, .070, .052], coat, .045, (1, 1, .78), head=.5)
    h = lambda u, w, z=0: (.42 + u * .80 + w * .60, .76 - u * .60 + w * .80, z)
    b.limb([h(0, .0), h(.09, .008), h(.185, -.008)], [.056, .046, .029], coat, .025, (1, 1, .84), head=1)
    b.limb([h(.03, -.035), h(.17, -.030)], [.038, .021], coat, .025, (1, 1, .76), head=1)
    b.limb([h(.205, -.014)], [.0255], dark, .015, head=1)
    b.limb([h(.080, .028, .040)], [.0115], (.16, .09, .02), .006, head=1, both=True)
    b.limb([h(.086, .029, .0465)], [.0065], (.004, .004, .004), .003, head=1, both=True)
    b.limb([h(.0, .015, .045), h(-.005, -.050, .075), h(.035, -.140, .082)], [.016, .026, .013], dark, .012, (1, 1, .5), head=1, both=True)
    b.limb([h(-.01, .048, .022), h(-.06, .100, .034), h(-.125, .115, .058)], [.017, .013, .005], (.06, .053, .045), .010, head=1, both=True)
    b.limb([h(.13, -.055), h(.125, -.125)], [.014, .004], dark, .015, head=1)
    b.limb([(.20, .50, .075), (.19, .33, .080), (.20, .19, .078)], [.070, .038, .025], coat, .03, both=True)
    b.limb([(.20, .19, .078), (.195, .06, .078)], [.024, .019], white, .012, both=True)
    b.limb([(.205, .018, .078)], [.024], HOOF, .012, both=True)
    b.limb([(-.27, .50, .075), (-.23, .35, .085), (-.32, .215, .08)], [.090, .052, .027], coat, .035, both=True)
    b.limb([(-.32, .215, .08), (-.295, .06, .08)], [.025, .019], white, .012, both=True)
    b.limb([(-.285, .018, .08)], [.024], HOOF, .012, both=True)
    b.limb([(-.40, .60, 0), (-.46, .665, 0), (-.485, .72, 0)], [.028, .022, .008], dark, .02, (1, 1, .7), tail=1)

    def paint(v, n, rgb):
        spot = np.clip((noise(v, .10, 8) - .45) * 6, 0, 1)[:, None] * (v[:, 1:2] > .3) * (v[:, :1] < .3)
        return (rgb * (1 - spot) + np.array(white) * spot) * (1 + .12 * noise(v, .05, 2))[:, None]
    return b.mesh(.0062, 6500, paint)


def dog():
    """Asleep in a ring, its nose under its tail."""
    b = Beast()
    coat, pale, dark = (.270, .150, .066), (.40, .28, .16), (.018, .014, .012)
    ring = lambda a, r=.185, y=.105: (np.cos(a) * r, y, np.sin(a) * r)
    b.limb([ring(-2.5), ring(-1.7), ring(-.9), ring(-.1), ring(.55, .175)], [.108, .102, .098, .106, .098], coat, .05, (1, .95, 1), breath=1)
    b.limb([ring(.55, .18, .12), ring(1.0, .20, .12), ring(1.35, .205, .10)], [.082, .066, .054], coat, .035, head=.5)
    b.limb([ring(1.42, .20, .088), ring(1.80, .185, .072), ring(2.12, .165, .052)], [.056, .042, .024], coat, .020, (1, .9, 1), head=.6)
    b.limb([ring(2.18, .162, .054)], [.0155], dark, .008, head=.6)
    b.limb([ring(1.62, .245, .092)], [.007], dark, .004, head=.6)
    b.limb([ring(1.30, .235, .135), ring(1.36, .285, .125), ring(1.52, .300, .095)], [.022, .024, .007], (.17, .085, .036), .012, (1, .75, 1), head=.6)
    b.limb([ring(1.26, .150, .140), ring(1.34, .115, .150), ring(1.52, .105, .120)], [.022, .024, .007], (.17, .085, .036), .012, (1, .75, 1), head=.6)
    b.limb([ring(-2.55, .155, .11), ring(-2.0, .05, .07), ring(2.4, .11, .035)], [.085, .046, .020], coat, .035)
    b.limb([ring(2.4, .11, .030), ring(1.7, .10, .024)], [.020, .019], pale, .012)
    b.limb([ring(.35, .13, .07), ring(1.2, .03, .045), ring(2.0, .11, .028)], [.055, .026, .020], coat, .03)
    b.limb([ring(2.0, .11, .028), ring(2.35, .15, .022)], [.020, .019], pale, .012)
    b.limb([ring(-2.75, .235, .09), ring(-3.05, .29, .05), ring(2.75, .285, .032), ring(2.35, .245, .030)], [.035, .027, .023, .010], coat, .02, tail=.3)

    def paint(v, n, rgb):
        under = np.clip(-n[:, 1:2] * .8 + .1, 0, 1) * (rgb.mean(1, keepdims=True) > .05)
        return (rgb * (1 - under) + np.array(pale) * under) * (1 + .16 * noise(v, .07, 5) + .06 * noise(v, .02, 6))[:, None]
    return b.mesh(.0058, 5500, paint)


def fowl(pose, coat, tail, comb=(.30, .018, .012)):
    b = Beast()
    beak, leg = (.33, .20, .055), (.36, .22, .06)
    b.limb([(-.085, .215, 0), (.0, .198, 0), (.075, .205, 0)], [.068, .088, .070], coat, .03, (1, 1, .86), breath=.6)
    b.limb([(.03, .21, .066), (-.06, .215, .066), (-.135, .235, .040)], [.040, .040, .010], tuple(np.array(coat) * .78), .014, (1, 1, .5), both=True)
    b.limb([(-.11, .24, 0), (-.175, .31, 0), (-.205, .385, 0)], [.050, .042, .016], tail, .025, (1, 1, .45), tail=1)
    if pose == "pecking":
        b.limb([(.085, .225, 0), (.165, .175, 0), (.200, .105, 0)], [.052, .034, .022], coat, .025, head=.6)
        hx, hy, c, s = .208, .085, .45, -.89
    else:
        b.limb([(.085, .235, 0), (.125, .310, 0), (.135, .365, 0)], [.052, .034, .023], coat, .025, head=.6)
        hx, hy, c, s = .143, .378, 1.0, -.12
    h = lambda u, w, z=0: (hx + u * c - w * s, hy + u * s + w * c, z)
    b.limb([h(0, 0)], [.0255], coat, .012, head=1)
    b.limb([h(.024, -.002), h(.052, -.008)], [.0095, .002], beak, .005, head=1)
    for i, tall in enumerate((.018, .025, .019, .012)):
        b.limb([h(.014 - i * .013, .020), h(.012 - i * .014, .024 + tall)], [.0065, .004], comb, .006, (1, 1, .5), head=1)
    b.limb([h(.022, -.022), h(.022, -.042)], [.006, .008], comb, .005, (1, 1, .6), head=1)
    b.limb([h(.010, .005, .0215)], [.0042], (.004, .003, .003), .002, head=1, both=True)
    b.limb([(.0, .145, .036), (-.006, .085, .038)], [.036, .013], coat, .018, both=True)
    b.limb([(-.006, .085, .038), (.004, .006, .038)], [.0068, .0062], leg, .004, both=True)
    for way in ((.048, .0), (.036, .026), (.036, -.026), (-.022, .0)):
        b.limb([(.004, .006, .038), (.004 + way[0], .004, .038 + way[1])], [.006, .0032], leg, .004, both=True)
    return b.mesh(.0036, 4200, lambda v, n, rgb: rgb * (1 + .30 * noise(v, .018, 4) * (v[:, 1] > .1))[:, None])


def bird(size, coat, breast, head_c, beak_c, leg_c, tail_long=1.0, wing=None, bill=1.0):
    """Sitting; `size` from beak to tail."""
    b = Beast()
    k = size
    wing = wing or tuple(np.array(coat) * .75)
    p = lambda x, y, z=0: (x * k, y * k, z * k)
    b.limb([p(-.16, .30), p(.02, .30), p(.15, .36)], [.125 * k, .165 * k, .130 * k], coat, .05 * k, (1, 1, .92), breath=.8)
    b.limb([p(.03, .245), p(.17, .31)], [.135 * k, .110 * k], breast, .04 * k, breath=1)
    b.limb([p(.18, .42), p(.225, .50)], [.095 * k, .088 * k], head_c, .04 * k, head=1)
    b.limb([p(.30, .505), p(.30 + .105 * bill, .485)], [.026 * k, .004 * k], beak_c, .010 * k, head=1)
    b.limb([p(.275, .530, .070)], [.0165 * k], (.004, .003, .003), .006 * k, head=1, both=True)
    b.limb([p(.09, .36, .135), p(-.12, .315, .145), p(-.36, .235, .060)], [.065 * k, .070 * k, .014 * k], wing, .022 * k, (1, 1, .42), both=True)
    b.limb([p(-.22, .275), p(-.40 - .12 * tail_long, .20 - .03 * tail_long)], [.070 * k, .046 * k], wing, .030 * k, (1, .32, 1), tail=1)
    b.limb([p(.03, .16, .055), p(.045, .01, .060)], [.020 * k, .013 * k], leg_c, .015 * k, both=True)
    for way in ((.10, .0), (.075, .05), (.075, -.05), (-.06, .0)):
        b.limb([p(.045, .010, .060), p(.045 + way[0], .008, .060 + way[1])], [.012 * k, .007 * k], leg_c, .008 * k, both=True)
    return b.mesh(.0135 * k, 1500 if size < .2 else 2200, lambda v, n, rgb: rgb * (1 + .14 * noise(v / k, .05, 4))[:, None])


def soaring():
    """A black kite as it circles overhead: flat wings with parted fingers, a forked tail. Wings bend
    where TEXCOORD_0.y grows."""
    v, f, c, w = [], [], [], []
    brown, pale, dark = (.060, .036, .021), (.155, .100, .060), (.018, .012, .009)

    def strip(front, back, colors, lift, tips):
        base = len(v)
        for a, b, col, up, t in zip(front, back, colors, lift, tips):
            v.extend([(a[0], up, a[1]), (b[0], up - .006, b[1])])
            c.extend([col, tuple(np.array(col) * .8)])
            w.extend([t, t])
        for i in range(len(front) - 1):
            q = base + i * 2
            f.extend([(q, q + 1, q + 2), (q + 1, q + 3, q + 2)])

    for s in (1, -1):
        strip([(.13, .04 * s), (.19, .20 * s), (.20, .40 * s), (.13, .56 * s)], [(-.13, .04 * s), (-.10, .20 * s), (-.05, .40 * s), (-.03, .54 * s)],
              [brown, brown, pale, brown], [0, .025, .035, .030], [0, .3, .6, .8])
        for i in range(5):
            a = np.radians(12 + i * 21)
            root = np.array((.115 - i * .034, (.55 - i * .006) * s))
            tip = root + np.array((np.cos(a + .35) * .10 - .03 * i, np.sin(a + .45) * .25 * s))
            side = np.array((.022, 0))
            strip([root + side, (root + tip) / 2 + side * .8, tip + side * .15], [root - side, (root + tip) / 2 - side * .8, tip - side * .15], [brown, dark, dark], [.03, .04, .062], [.8, .9, 1])
    strip([(-.18, -.035), (-.42, -.125), (-.44, -.06)], [(-.18, .0), (-.36, .0), (-.385, 0)], [brown, brown, dark], [0, 0, 0], [0, 0, 0])
    strip([(-.18, .0), (-.36, .0), (-.385, 0)], [(-.18, .035), (-.42, .125), (-.44, .06)], [brown, brown, dark], [0, 0, 0], [0, 0, 0])
    b = Beast().limb([(.25, .005, 0), (.16, 0, 0), (-.05, -.01, 0), (-.24, .0, 0)], [.030, .046, .055, .024], brown, .03)
    b.limb([(.26, .006, 0), (.305, -.004, 0)], [.012, .003], (.05, .04, .02), .01)
    bv, bf, bn, bc, _, _ = b.mesh(.008, 700)
    v, c, w = np.array(v, float), np.array(c, float), np.array(w, float)
    n = np.tile((0.0, 1.0, 0.0), (len(v), 1))
    f = np.array(f) + len(bv)
    moves = np.zeros((len(bv) + len(v), 2))
    moves[len(bv):, 1] = w
    return (np.concatenate([bv, v]), np.concatenate([bf, f]), np.concatenate([bn, n]), np.concatenate([bc, c]), moves, np.zeros(len(moves)))


MAKE = {
    "bullock_standing": lambda: bullock("standing"),
    "bullock_eating": lambda: bullock("eating"),
    "bullock_lying": lambda: bullock("lying"),
    "goat": goat,
    "dog": dog,
    "hen": lambda: fowl("standing", (.200, .080, .030), (.045, .026, .016)),
    "hen_pecking": lambda: fowl("pecking", (.34, .27, .18), (.10, .07, .045)),
    "sparrow": lambda: bird(.145, (.130, .078, .040), (.33, .28, .21), (.125, .105, .085), (.06, .05, .04), (.18, .10, .07), .7, (.090, .046, .020), .7),
    "pigeon": lambda: bird(.32, (.200, .196, .194), (.165, .148, .150), (.072, .082, .080), (.09, .08, .08), (.33, .060, .050), .8, (.235, .230, .226), .6),
    "crow": lambda: bird(.42, (.020, .021, .024), (.115, .112, .110), (.010, .010, .012), (.009, .009, .010), (.012, .012, .012), .9, (.010, .010, .013), 1.35),
    "kite": soaring,
}

if __name__ == "__main__":
    for name in sys.argv[1:] or MAKE:
        write(name, MAKE[name]())
