"""The few movements this small cast needs, set key by key with the same solver that found the stances.

A clip is a list of moments; each names only what changes. Between moments everything eases without overshooting. The
feet are planted by the solver in every frame, so a shift of weight never slides a sole. Breath and the small unrest of
someone standing are laid over all of it. Looking at somebody, blinking, speaking and walking are not in here: the game
decides those (scripts/cast/bearing.gd).
"""
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree

import rig as R
from head import Part, grid, tube

FPS = 20
SOFT = {1: (12, 16, 14), 2: (20, 30, 18), 3: (24, 34, 20), 4: (28, 38, 22), 5: (30, 40, 24)}
OPEN = {1: (4, 6, 4), 2: (8, 14, 8), 3: (10, 16, 10), 4: (12, 18, 10), 5: (14, 20, 12)}
PINCH = {1: (26, 22, 18), 2: (44, 40, 22), 3: (48, 46, 26), 4: (52, 52, 30), 5: (52, 54, 32)}
GRASP = {1: (30, 24, 20), 2: (58, 62, 34), 3: (62, 66, 36), 4: (64, 68, 38), 5: (62, 68, 38)}
CRADLE = {1: (6, 12, 10), 2: (22, 26, 16), 3: (26, 30, 18), 4: (30, 34, 20), 5: (34, 36, 22)}

GARMENT = (0.42, 0.46)  # the little shirt that Mother folds, breadth and length


def _key(d):
    out = {}
    for k, v in d.items():
        if k.startswith("fingers"):
            for a, c in v.items():
                out["%s/%s" % (k, a)] = np.array(list(c)[:3], float)
        elif k.startswith(("palm", "sole")):
            out[k + "/w"], out[k + "/n"] = (np.array(x, float) for x in v)
        else:
            out[k] = np.atleast_1d(np.array(v, float))
    return out


def _pose(flat):
    out = {}
    for k, v in flat.items():
        if k.startswith("fingers"):
            n, a = k.split("/")
            out.setdefault(n, {})[int(a)] = tuple(v)
        elif k.startswith(("palm", "sole")):
            n, j = k.split("/")
            out.setdefault(n, [None, None])[0 if j == "w" else 1] = v
        else:
            out[k] = v[0] if len(v) == 1 else v
    return out


def base_pose(p):
    pose = dict(p.b.pose)
    f = pose.pop("fingers")
    for s in R.SIDES:
        pose.setdefault("fingers." + s, f)
        pose.setdefault("heel." + s, 0.0)
        pose.setdefault("clavicle." + s, (0, 0, 0))
    return pose


def play(p, moments, length, loop=True, breath=1.0, unrest=1.0, seed=1):
    """moments: [(second, {what changes})]. Yields (second, pose) for each frame."""
    base = _key(base_pose(p))
    state, rows = dict(base), []
    for t, change in moments:
        new = _key(change)
        for k, v in new.items():
            if k.startswith("+"):
                state[k[1:]] = base[k[1:]] + v
            else:
                state[k] = v
        rows.append((t, dict(state)))
    if loop:
        rows.append((length, rows[0][1]))
    times = np.array([r[0] for r in rows])
    lines = {}
    for k in base:
        v = np.stack([r[1][k] for r in rows])
        lines[k] = PchipInterpolator(times, v) if len(times) > 1 and np.ptp(v, axis=0).max() > 1e-9 else v[0]
    count = int(round(length * FPS))
    for i in range(count + 1):
        t = i / FPS
        flat = {k: (l(min(t, times[-1])) if callable(l) else l).copy() for k, l in lines.items()}
        # Whole numbers of cycles in the clip, so that the end meets the beginning.
        w = 2 * np.pi * t / length
        b = np.sin(w * max(1, round(length / 3.9)))
        flat["ribs"] = flat["ribs"] + np.array([-0.75, 0, 0]) * b * breath
        flat["chest"] = flat["chest"] + np.array([-0.45, 0, 0]) * b * breath
        flat["head"] = flat["head"] + np.array([0.8, 0, 0]) * b * breath
        for s, k in (("L", 1), ("R", -1)):
            flat["clavicle." + s] = flat["clavicle." + s] + np.array([0, 0, 0.9 * k]) * b * breath
            flat["wrist." + s] = flat["wrist." + s] + np.array([0, 0.0022, 0.0012]) * b * breath
        a = np.sin(w + seed) * 0.7 + np.sin(2 * w + seed * 2.1) * 0.3
        flat["move"] = flat["move"] + np.array([0.0065 * a, -0.0008 * abs(a), 0.003 * np.sin(w * 2 + seed)]) * unrest * p.b.scale
        flat["hips"] = flat["hips"] + np.array([0, 0, -0.55 * a]) * unrest
        flat["spine"] = flat["spine"] + np.array([0, 0, 0.55 * a]) * unrest
        yield t, _pose(flat)


# ------------------------------------------------------------------ who does what

def clips(p):
    n = p.stance if p.seated else p.kind
    out = {}
    if n == "carter_sat":
        # He rubs a thumb along the side of a finger, looks at the road, and lets his weight down again.
        out["idle"] = dict(length=11.7, breath=1.15, unrest=0.35, moments=[
            (0, {"fingers.L": SOFT, "fingers.R": SOFT}), (2.6, {"fingers.R": PINCH}), (3.6, {"fingers.R": SOFT}), (4.4, {"fingers.R": PINCH}), (5.2, {"fingers.R": SOFT}),
            (6.4, {"+spine": (-4, 0, 0), "+ribs": (-2, 0, 0)}), (8.0, {"+spine": (0, 0, 0), "+ribs": (0.6, 0, 0)})])
    if n == "grandfather_sat":
        # Breath, and now and then a thumb over the back of the other hand.
        out["idle"] = dict(length=11.7, breath=1.3, unrest=0.25, moments=[
            (0, {}), (3.6, {"+ribs": (1.4, 0.8, 0), "fingers.L": {**p.b.pose["fingers.L"], 1: (26, 24, 20)}}), (4.9, {"fingers.L": p.b.pose["fingers.L"]}), (8.2, {"+ribs": (0.2, -0.8, 0)})])
    if n == "sister_sat":
        base = base_pose(p)
        shift = lambda s, x, y, zz: np.array(base["wrist." + s]) + np.array([x, y, zz])
        out["idle"] = dict(length=9.75, unrest=0.5, moments=[
            (0, {}), (1.6, {"wrist.R": shift("R", 0.012, 0.014, 0.0), "fingers.R": PINCH}), (2.7, {"wrist.R": base["wrist.R"]}), (4.4, {"+spine": (3, 3, 0), "fingers.L": PINCH}),
            (6.0, {"fingers.L": base["fingers.L"], "fingers.R": base["fingers.R"], "+spine": (0, -2, 0)}), (8.1, {"+spine": (0, 0, 0)})])
    if n in ("mother", "neighbour"):
        k = p.b.scale / 0.985 if n == "mother" else p.b.scale / 0.97
        q = lambda x, y, zz: tuple(np.array([x, y, zz]) * k)
        # One hand over the other at the waist.
        rest = {"wrist.L": q(0.088, 0.930, 0.190), "elbow.L": (0.75, -0.2, -0.75), "palm.L": ((-0.90, -0.28, 0.24), (-0.10, -0.30, -0.95)), "fingers.L": SOFT,
                "wrist.R": q(-0.072, 0.962, 0.218), "elbow.R": (-0.75, -0.2, -0.75), "palm.R": ((0.86, -0.34, 0.28), (0.06, -0.42, -0.90)), "fingers.R": SOFT}
        if n == "neighbour":
            # She keeps her arms: one across, the other hand at her chin when there is something to consider.
            rest = {"wrist.L": q(-0.035, 0.945, 0.205), "elbow.L": (0.9, -0.3, -0.4), "palm.L": ((-0.94, 0.05, 0.10), (-0.10, 0.25, -0.95)), "fingers.L": SOFT,
                    "wrist.R": q(-0.050, 0.985, 0.225), "elbow.R": (-0.8, -0.5, -0.2), "palm.R": ((0.80, 0.30, 0.30), (0.20, 0.10, -0.95)), "fingers.R": SOFT}
        out["idle"] = dict(length=11.7, moments=[(0, rest), (3.9, {"+ribs": (0.8, -1.5, 0)}), (6.2, {"+ribs": (0.0, 1.0, 0), "wrist.R": np.array(rest["wrist.R"]) + np.array([0.006, -0.004, 0])}), (9.5, {"+ribs": (0.4, 0, 0)})])
        out["hold"] = dict(length=7.8, moments=[
            (0, {"wrist.L": q(0.125, 0.900, 0.205), "elbow.L": (0.6, -0.4, -0.8), "palm.L": ((-0.55, 0.10, 0.80), (-0.45, 0.88, 0.05)), "fingers.L": CRADLE,
                 "wrist.R": q(-0.130, 0.925, 0.215), "elbow.R": (-0.6, -0.4, -0.8), "palm.R": ((0.60, 0.05, 0.78), (0.60, 0.78, -0.15)), "fingers.R": CRADLE,
                 "+spine": (-2.5, 0, 0), "+ribs": (0, 2, 0)}),
            (4.6, {"+ribs": (0.6, -1.0, 0)}), (5.1, {"+ribs": (-0.6, -1.0, 0), "+clavicle.L": (0, 0, 2.5), "+clavicle.R": (0, 0, -2.5)}), (5.9, {"+ribs": (0.4, 0.5, 0), "+clavicle.L": (0, 0, 0), "+clavicle.R": (0, 0, 0)})])
    if p.name == "mother":
        out["fold"] = folding(p)
    if n == "father":
        easy = {"fingers.L": SOFT, "fingers.R": SOFT}
        # He turns his wrist and looks at an empty hand; then lets it drop.
        out["idle"] = dict(length=15.6, moments=[
            (0, easy), (5.0, {}), (6.6, {"wrist.R": (-0.215, 0.905, 0.200), "palm.R": ((0.25, -0.62, 0.74), (0.55, 0.55, 0.60)), "elbow.R": (-0.5, 0, -0.9), "fingers.R": OPEN, "+neck": (4, 0, 0)}),
            (8.4, {"fingers.R": SOFT}), (9.3, {"fingers.R": PINCH}), (11.6, {"wrist.R": p.b.pose["wrist.R"], "palm.R": p.b.pose["palm.R"], "elbow.R": p.b.pose["elbow.R"], "fingers.R": SOFT, "+neck": (0, 0, 0)})])
        # Both arms under and round the bundle, held against the breast. Every so often it has to be hitched up.
        held = {"wrist.L": (0.150, 0.985, 0.225), "elbow.L": (0.55, -0.4, -0.8), "palm.L": ((-0.62, 0.16, 0.76), (-0.62, 0.72, -0.30)), "fingers.L": CRADLE,
                "wrist.R": (-0.165, 1.075, 0.255), "elbow.R": (-0.6, -0.3, -0.8), "palm.R": ((0.66, 0.22, 0.70), (0.72, 0.18, -0.60)), "fingers.R": CRADLE,
                "+spine": (-4, 0, 0), "+chest": (-1.5, 0, 0), "+head": (3, 0, 0)}
        up = np.array([0, 0.030, 0.0])
        out["hold"] = dict(length=11.7, grip=[(0, 0), (6.4, 0), (6.75, -0.010), (7.15, 0.034), (7.9, 0.0), (11.7, 0)], moments=[
            (0, held), (6.4, {}), (6.75, {"+move": (0, -0.018, 0), "wrist.L": np.array(held["wrist.L"]) - up * 0.33, "wrist.R": np.array(held["wrist.R"]) - up * 0.33}),
            (7.15, {"+move": (0, 0.0, -0.004), "wrist.L": np.array(held["wrist.L"]) + up * 1.1, "wrist.R": np.array(held["wrist.R"]) + up * 1.1, "+ribs": (-2.0, 0, 0), "+clavicle.L": (0, 0, 3), "+clavicle.R": (0, 0, -3)}),
            (7.9, {"+move": (0, 0, 0), "wrist.L": held["wrist.L"], "wrist.R": held["wrist.R"], "+ribs": (0.8, 0, 0), "+clavicle.L": (0, 0, 0), "+clavicle.R": (0, 0, 0)}),
            (9.6, {"+ribs": (0, 0, 0), "+head": (3, 5, 0)})])
    if n == "grandfather":
        stick = {"fingers.R": GRASP, "fingers.L": SOFT}
        out["idle"] = dict(length=11.7, breath=1.25, moments=[(0, stick), (4.5, {"+ribs": (1.2, 1.0, 0)}), (8.3, {"+ribs": (0.2, -0.8, 0), "fingers.L": OPEN}), (9.4, {"fingers.L": SOFT})])
        # The chadar has slipped. The free hand finds its edge, draws it up and across, and stays there a moment.
        c = p.edge
        out["shawl"] = dict(length=10.4, breath=1.1, shawl=[(0, (0, 0, 0)), (2.45, (0, 0, 0)), (2.9, (0.004, -0.008, 0.012)), (4.0, (-0.050, 0.078, 0.020)), (4.7, (-0.072, 0.062, 0.006)), (6.3, (-0.066, 0.056, 0.004)), (8.6, (-0.030, 0.028, 0.0)), (10.4, (0, 0, 0))], moments=[
            (0, stick), (0.9, {"+neck": (3, 0, 0), "+head": (4, 6, 2)}),
            (2.3, {"wrist.L": c + np.array([0.075, -0.075, 0.048]), "elbow.L": (0.9, -0.55, -0.35), "palm.L": ((-0.66, 0.70, 0.02), (-0.28, -0.20, -0.94)), "fingers.L": OPEN, "+ribs": (1.5, 3, 0)}),
            (2.75, {"wrist.L": c + np.array([0.070, -0.072, 0.040]), "fingers.L": GRASP}),
            (4.0, {"wrist.L": c + np.array([0.020, 0.006, 0.060]), "+clavicle.L": (0, 2, 7), "+ribs": (-1.0, -3, 1.5), "+neck": (0, 0, 0), "+head": (0, -4, -3)}),
            (4.7, {"wrist.L": c + np.array([-0.002, -0.010, 0.046]), "+clavicle.L": (0, 0, 1), "+ribs": (0.5, -2, 0)}),
            (6.3, {"wrist.L": c + np.array([0.004, -0.016, 0.044]), "+head": (0, 0, 0)}),
            (7.0, {"fingers.L": OPEN, "wrist.L": c + np.array([0.022, -0.080, 0.062])}),
            (8.9, {"wrist.L": p.b.pose["wrist.L"], "elbow.L": p.b.pose["elbow.L"], "palm.L": p.b.pose["palm.L"], "fingers.L": SOFT, "+ribs": (0, 0, 0), "+clavicle.L": (0, 0, 0)})])
    if n == "sister":
        k = p.b.scale / 1.217 if p.name == "sister" else p.b.heads["hand.L"][1] / 0.56 * 0.985
        q = lambda x, y, zz: tuple(np.array([x, y, zz]) * k)
        # Both hands busy with the front of her shirt.
        rest = {"wrist.L": q(0.062, 0.640, 0.130), "elbow.L": (0.8, -0.2, -0.7), "palm.L": ((-0.72, -0.62, 0.22), (-0.25, 0.0, -0.96)), "fingers.L": PINCH,
                "wrist.R": q(-0.058, 0.648, 0.138), "elbow.R": (-0.8, -0.2, -0.7), "palm.R": ((0.72, -0.62, 0.22), (0.25, 0.0, -0.96)), "fingers.R": PINCH}
        out["idle"] = dict(length=9.75, unrest=1.9, moments=[(0, rest), (1.8, {"fingers.L": SOFT, "+hips": (0, 4, 0)}), (2.5, {"fingers.L": PINCH}), (4.2, {"+hips": (0, -5, 0), "wrist.R": q(-0.050, 0.662, 0.142)}),
                                                           (5.0, {"wrist.R": q(-0.058, 0.648, 0.138), "fingers.R": SOFT}), (6.1, {"fingers.R": PINCH, "+hips": (0, 2, 0)}), (8.0, {"+hips": (0, 0, 0)})])
        # Something is heard from over there. The hands stop first; then she grows by the height of her heels.
        out["glance"] = dict(length=7.8, unrest=0.5, moments=[
            (0, rest), (0.8, {"fingers.L": SOFT, "fingers.R": SOFT}), (1.5, {"+chest": (-3, 0, 0), "+ribs": (-3, 5, 0), "+neck": (-3, 0, 0), "wrist.R": q(-0.060, 0.690, 0.140)}),
            (2.4, {"+heel.L": 13, "+heel.R": 17, "+move": (0.010, 0.016, 0.022), "wrist.R": q(-0.044, 0.770, 0.125), "palm.R": ((0.55, 0.60, 0.35), (0.20, -0.20, -0.95)), "+hips": (0, 7, 0)}),
            (4.2, {"+ribs": (-3, 7, 0)}), (5.0, {"+heel.L": 0, "+heel.R": 0, "+move": (0, 0, 0), "+hips": (0, 3, 0)}),
            (6.4, {**rest, "+chest": (0, 0, 0), "+ribs": (0, 0, 0), "+neck": (0, 0, 0), "+hips": (0, 0, 0)})])
    if n == "reader":
        out["idle"] = dict(length=11.7, moments=[
            (0, {"wrist.L": (0.075, 0.945, 0.205), "elbow.L": (0.8, -0.2, -0.7), "palm.L": ((-0.90, -0.25, 0.25), (-0.05, -0.25, -0.96)), "fingers.L": SOFT,
                 "wrist.R": (-0.060, 0.985, 0.235), "elbow.R": (-0.8, -0.2, -0.7), "palm.R": ((0.86, -0.34, 0.28), (0.06, -0.42, -0.90)), "fingers.R": SOFT}),
            (5.2, {"+ribs": (0.6, 1.5, 0)}), (8.8, {"+ribs": (0.2, -1.0, 0)})])
        out["hold"] = dict(length=9.75, moments=[
            (0, {"wrist.L": (0.205, 1.085, 0.335), "elbow.L": (0.7, -0.7, -0.4), "palm.L": ((-0.10, 0.86, 0.42), (-0.90, -0.05, -0.30)), "fingers.L": PINCH,
                 "wrist.R": (-0.210, 1.065, 0.335), "elbow.R": (-0.7, -0.7, -0.4), "palm.R": ((0.10, 0.86, 0.42), (0.90, -0.05, -0.30)), "fingers.R": PINCH, "+neck": (3, 0, 0)}),
            (6.0, {}), (6.8, {"wrist.R": (-0.205, 1.078, 0.330)}), (7.6, {"wrist.R": (-0.210, 1.065, 0.335)})])
    return out


# ------------------------------------------------------------------ Mother folds a child's shirt

def folding(p):
    """She takes it from the pile, opens it, folds it in half and in half again, smooths it, and lays it back. In between
    she stops, the way one does over something that belongs to somebody."""
    k = p.b.scale / 0.985
    q = lambda x, y, zz: np.array([x, y, zz]) * k
    down = {"wrist.L": q(0.120, 0.760, 0.420), "wrist.R": q(-0.115, 0.765, 0.425), "elbow.L": (0.7, 0.1, -0.7), "elbow.R": (-0.7, 0.1, -0.7),
            "palm.L": ((-0.45, -0.35, 0.80), (-0.45, -0.75, -0.30)), "palm.R": ((0.45, -0.35, 0.80), (0.45, -0.75, -0.30)), "fingers.L": CRADLE, "fingers.R": CRADLE,
            "+hips": (9, 0, 0), "+spine": (9, 0, 0), "+chest": (7, 0, 0), "+neck": (4, 0, 0), "+head": (-4, 0, 0), "+move": (0, -0.006, -0.050)}
    level = {"+hips": (0, 0, 0), "+spine": (0, 0, 0), "+chest": (1, 0, 0), "+neck": (4, 0, 0), "+head": (4, 0, 0), "+move": (0, 0, 0)}
    hold_l, hold_r = ((-0.35, 0.10, 0.90), (-0.75, -0.55, -0.20)), ((0.35, 0.10, 0.90), (0.75, -0.55, -0.20))
    m = [
        (0.0, down), (0.5, {"fingers.L": PINCH, "fingers.R": PINCH}),
        (2.0, {**level, "wrist.L": q(0.175, 1.065, 0.285), "wrist.R": q(-0.175, 1.070, 0.285), "palm.L": hold_l, "palm.R": hold_r}),
        (2.7, {"wrist.L": q(0.200, 1.085, 0.300), "wrist.R": q(-0.200, 1.090, 0.300)}),
        (4.0, {"+head": (3, 0, 0)}),
        # The right corner is brought over to the left.
        (5.3, {"wrist.R": q(0.020, 1.120, 0.365), "wrist.L": q(0.165, 1.080, 0.275), "+ribs": (0, 6, 0), "+head": (5, 7, 0)}),
        (6.0, {"wrist.R": q(0.115, 1.095, 0.315), "wrist.L": q(0.160, 1.075, 0.265), "fingers.R": OPEN}),
        # Then the hand slides back to the fold and takes it there.
        (7.1, {"wrist.R": q(-0.085, 1.075, 0.300), "+ribs": (0, 1, 0), "+head": (6, 0, 0)}), (7.4, {"fingers.R": PINCH}),
        # The lower half goes up and under.
        (8.9, {"wrist.R": q(-0.075, 0.930, 0.300), "wrist.L": q(0.120, 0.985, 0.225), "palm.L": ((-0.80, 0.02, 0.58), (-0.10, 0.98, 0.05)), "fingers.L": CRADLE, "+head": (8, 2, 0)}),
        (9.8, {"wrist.R": q(-0.085, 1.075, 0.255), "palm.R": ((0.55, -0.10, 0.80), (0.10, -0.97, -0.12)), "fingers.R": OPEN}),
        # Smoothed twice, the second time for no reason.
        (10.6, {"wrist.R": q(-0.020, 1.068, 0.225), "palm.R": ((0.55, -0.20, 0.80), (0.10, -0.97, -0.12))}), (11.5, {"wrist.R": q(-0.085, 1.066, 0.245)}), (12.3, {"wrist.R": q(-0.030, 1.064, 0.222)}),
        (14.6, {"wrist.R": q(-0.040, 1.060, 0.225), "+head": (6, 0, 1.5), "+ribs": (1.5, 0, 0), "fingers.R": CRADLE}),
        (15.4, {"+ribs": (0, 0, 0)}),
        (17.6, {**down}), (19.0, {}),
    ]
    return dict(length=19.5, moments=m, garment=True)


def packet(at, c, k, W):
    """The shirt folded twice, on the hand at `at`: three points of column c, each layer lying on the last."""
    x = at + np.array([0.075 * k - (W * 0.5 if c == 1 else 0.0), 0.024 * k, 0.012 * k])
    low, high = {0: (0.000, 0.021), 1: (0.0035, 0.0175), 2: (0.007, 0.014)}[c]
    return x + np.array([0, low, -0.050]) * k, x + np.array([0, (low + high) / 2, 0.072]) * k, x + np.array([0, high, -0.046]) * k


def garment_rows(p, hands, t):
    """Nine points of the shirt for a moment of the clip: rows from the shoulders down, columns from her left to her right."""
    k = p.b.scale / 0.985
    W, H = GARMENT[0] * k, GARMENT[1] * k
    left, right = hands
    ss = lambda a, b: float(np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1)))
    opened = ss(0.6, 2.5) * (1 - ss(15.6, 15.7))
    half = ss(4.1, 6.0)
    up = ss(8.0, 9.8)
    out = np.zeros((3, 3, 3))
    # A flat packet on the pile, or on her left forearm once it is folded.
    l, r = left.copy(), right.copy()
    if t < 15.0:
        a = l
        if t > 6.2:
            r = l + (np.array([-W / 2, 0, 0.02 * k]) if t > 7.6 else (np.array([-W / 2, 0, 0.03 * k])))
        far = l + (right - left) * min(1.0, W / max(np.linalg.norm(right - left), 1e-3)) if t < 6.2 else l + np.array([-0.012, 0.004, 0.018]) * k
        across = far - l
        gap = np.linalg.norm(across)
        fold = np.sqrt(max((W / 2) ** 2 - (gap / 2) ** 2, 0))
        mid = (l + far) / 2 + np.array([-0.70 * fold, -0.10 * fold, 0.70 * fold]) * (1 if half > 0 else 0.35) + np.array([0, -0.018 * k, 0]) * (1 - half)
        for c, x in enumerate((l, mid, far)):
            out[0, c] = x
            fall = np.array([0, -1.0, 0.02])
            for i in (1, 2):
                swing = 0.018 * k * i * np.sin(3.2 * t + c * 0.8 - i * 0.6) * (0.35 + ss(1.0, 2.2) * (1 - ss(3.0, 4.0)))
                out[i, c] = x + fall * H * 0.5 * i + np.array([0, 0, swing])
        if up > 0:
            # Turned up from below round the middle row, to lie on the forearm.
            flat = lambda x: np.array([x[0], 0, 0])
            for c in range(3):
                top = out[0, c]
                rows = packet(l, c, k, W)
                for i in range(3):
                    arc = np.sin(np.pi * up) * np.array([0, -0.02 * i, 0.07 * i]) * k
                    out[i, c] = out[i, c] * (1 - up) + rows[i] * up + arc
    else:
        for c in range(3):
            for i, x in enumerate(packet(l, c, k, W)):
                out[i, c] = x
    if t < 2.5:
        # Coming off the pile it is still the packet, and falls open as it is lifted.
        lie = (left + right) / 2 + np.array([-0.030, 0.0, 0.0]) * k
        for c in range(3):
            for i, pack in enumerate(packet(lie, c, k, W)):
                out[i, c] = pack * (1 - opened) + out[i, c] * opened
    if t > 17.2:
        u = ss(17.4, 19.3)
        a = garment_rows(p, (left, right), 0.0) if u > 0 else out
        out = out * (1 - u) + a * u
    return out


# ------------------------------------------------------------------ bones and things that belong to a person

def extra_bones(p):
    n = p.name
    p.bone("grip", (0, 1.10, 0.27), (0, 1.16, 0.27), None)
    if n == "grandfather":
        h = p.b.heads["hand.R"]
        f = p.b.heads["f31.R"]
        top = h * 0.25 + f * 0.75
        p.stick_foot = np.array([top[0] - 0.035, 0.0, top[2] + 0.075])
        if p.seated:
            top = f + np.array([0.004, -0.030, 0.0])
            p.stick_foot = np.array([0.0, 0.0, top[2] + 0.055])
        p.stick_top = top
        p.bone("stick", top, p.stick_foot, None)
        over = p.wear["over_v"]
        edge = p.border(p.wear["over_uv"], np.array([p.wear["over_uv"][..., 0].max(), p.wear["over_uv"][..., 1].max()]))
        near = np.unique(p.wear["over_f"][edge < 0.03])
        want = p.b.heads["upperarm.L"] * [0.62, 1, 1] + np.array([0, -0.115, 0.13])
        if len(near) == 0:
            near = np.arange(len(over))
        d = np.linalg.norm(over[near] - want, axis=1)
        p.edge = over[near][np.argsort(d)[:6]].mean(0)
        p.bone("shawl.L", p.edge, p.edge + np.array([0, 0.06, 0]), "ribs")
    if n == "mother":
        k = p.b.scale / 0.985
        for i in range(3):
            for c in range(3):
                x = np.array([(1 - c) * GARMENT[0] / 2 * k, 1.07 * k - i * GARMENT[1] / 2 * k, 0.34 * k])
                p.bone("cloth%d%d" % (i, c), x, x + np.array([0, 0.03, 0]), None)


def extra_weights(p, kind, v, w):
    if p.name == "grandfather" and kind == "over":
        d = np.linalg.norm((v - p.edge) * [1.0, 0.80, 1.0], axis=1)
        pull = np.exp(-(d / 0.115) ** 2) * (v[:, 2] > p.b.heads["ribs"][2] - 0.02)
        w = w * (1 - pull[:, None])
        w[:, p.column("shawl.L")] += pull
    return w


def extra_parts(p):
    if p.name == "grandfather":
        t = np.linspace(0, 1, 9)[:, None]
        over = np.array([0, 0.055 if not p.seated else 0.012, -0.004])
        line = p.stick_top + over + (p.stick_foot - p.stick_top - over) * t
        line = line + np.stack([0.0035 * np.sin(t[:, 0] * 7), 0 * t[:, 0], 0.003 * np.sin(t[:, 0] * 5 + 1)], 1)
        g = tube("wood", line, 0.0118, around=9)
        n = len(line)
        for a in range(10):
            for i in range(n):
                c = line[i]
                g.v[a * n + i] = c + (g.v[a * n + i] - c) * (1.12 - 0.35 * i / (n - 1))
        cap = tube("wood", np.array([line[0] + [0, 0.003, 0], line[0] + [0, 0.004, 0]]), 0.012, around=9)
        cap.v[1::2] = line[0] + [0, 0.006, 0]
        for x in (g, cap):
            p.add(x, p.rigid(len(x.v), "stick"))
    if p.name == "mother":
        k = p.b.scale / 0.985
        W, H = GARMENT[0] * k, GARMENT[1] * k
        a, b = 25, 27
        pts, uv = np.zeros((a, b, 3)), np.zeros((a, b, 2))
        w = np.zeros((a * b, 96))
        for i in range(a):
            for j in range(b):
                x, y = i / (a - 1), j / (b - 1)
                # A small shirt lying flat: neck, shoulders and stub sleeves are cut into the outline.
                shoulder = 0.018 * np.exp(-((x - 0.5) / 0.10) ** 2)
                narrow = 1 - 0.20 * np.clip((y - 0.33) / 0.10, 0, 1)
                xx = 0.5 + (x - 0.5) * narrow
                pts[i, j] = (W / 2 - xx * W, 1.07 * k - y * H - shoulder * (1 - y) ** 6, 0.34 * k + 0.0035 * k * np.sin(xx * 19 + 2 * y) * y)
                uv[i, j] = (xx * W / 0.09, y * H / 0.09)
                # Between the nine points the cloth is shared out smoothly.
                for r in range(3):
                    for c in range(3):
                        s = max(1 - abs(y * 2 - r), 0) * max(1 - abs(xx * 2 - c), 0)
                        w[i * b + j, p.column("cloth%d%d" % (r, c))] = s
        g = grid("stripe", pts, uv)
        g.tint, g.place = (1.0, 0.97, 0.88), "garment"
        g.colour[:, 3] = 0
        g.apart = True
        p.add(g, w, "garment")


def follow(line, t):
    times = [x[0] for x in line]
    return PchipInterpolator(times, np.array([np.atleast_1d(x[1]) for x in line], float))(t)


# ------------------------------------------------------------------ into Blender

def author(p, arm):
    import bpy
    from mathutils import Matrix
    turn = np.eye(4)
    turn[:3, :3] = [[1, 0, 0], [0, 0, -1], [0, 1, 0]]
    back = turn.T
    rest = {n: np.array(arm.data.bones[n].matrix_local) for n in p.bones}
    still = {n: np.linalg.inv(p.b.world[n]) for n in R.ORDER}
    bpy.context.scene.render.fps = FPS
    arm.animation_data_create()
    names = {}
    for name, clip in clips(p).items():
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        arm.animation_data.action = action
        rows = {n: [] for n in p.bones}
        for t, pose in play(p, clip["moments"], clip["length"], breath=clip.get("breath", 1.0), unrest=clip.get("unrest", 1.0), seed=1 + len(names)):
            world = p.b.rig.solve(pose)
            moved = {n: world[n] @ still[n] for n in R.ORDER}
            free = lambda d: np.block([[np.eye(3), np.array(d, float).reshape(3, 1)], [np.zeros((1, 3)), np.ones((1, 1))]])
            for n in p.bones:
                if n not in moved:
                    parent = p.at[n][2]
                    moved[n] = moved[parent] if parent else np.eye(4)
            if "grip" in clip:
                moved["grip"] = free((0, float(follow(clip["grip"], t)[0]), 0))
            if "shawl" in clip:
                moved["shawl.L"] = moved["ribs"] @ free(follow(clip["shawl"], t))
            if "cloth00" in p.bones:
                if clip.get("garment"):
                    tips = []
                    for s in R.SIDES:
                        h = world["f21." + s]
                        a = h[:3, :3] @ p.b.rig.tail["f22." + s] + h[:3, 3]
                        tips.append(a)
                    now = garment_rows(p, tips, t)
                    for i in range(3):
                        for c in range(3):
                            n = "cloth%d%d" % (i, c)
                            moved[n] = free(now[i, c] - p.at[n][0])
            for n in p.bones:
                rows[n].append(moved[n])
        frames = len(rows["hips"])
        for n in p.bones:
            pb = arm.pose.bones[n]
            pb.rotation_mode = "QUATERNION"
            parent = p.at[n][2]
            place, spin = np.zeros((frames, 3)), np.zeros((frames, 4))
            last = None
            for i in range(frames):
                m = turn @ rows[n][i] @ back @ rest[n]
                if parent:
                    up = turn @ rows[parent][i] @ back @ rest[parent]
                    local = np.linalg.inv(np.linalg.inv(rest[parent]) @ rest[n]) @ np.linalg.inv(up) @ m
                else:
                    local = np.linalg.inv(rest[n]) @ m
                q = Matrix(local[:3, :3].tolist()).to_quaternion()
                if last is not None and last.dot(q) < 0:
                    q.negate()
                last = q.copy()
                place[i], spin[i] = local[:3, 3], q[:]
            path = 'pose.bones["%s"].' % n
            curves = []
            if np.ptp(place, axis=0).max() > 2e-5 or np.abs(place).max() > 2e-5:
                curves += [("location", c, place[:, c]) for c in range(3)]
            if np.ptp(spin, axis=0).max() > 1e-5 or abs(spin[0, 0]) < 0.99999:
                curves += [("rotation_quaternion", c, spin[:, c]) for c in range(4)]
            for what, c, values in curves:
                f = action.fcurve_ensure_for_datablock(arm, path + what, index=c)
                f.keyframe_points.add(frames)
                f.keyframe_points.foreach_set("co", np.stack([np.arange(frames), values], 1).ravel())
                f.update()
        names[name] = frames
    arm.animation_data.action = bpy.data.actions.get("idle")
    print("  ", "clips", names)
