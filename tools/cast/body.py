"""A person's body: shaped, scaled to the eye height the game knows, and standing."""
import numpy as np

import mh
import rig as R
from people import FITS, PEOPLE
from stance import EYES, SEATED, STANCE

BASE = mh.Base()


class Body:
    def __init__(self, name, stance=None, soft_knees=0.993):
        stance = stance or name
        raw = mh.shape(BASE, PEOPLE[name]) / 10.0
        cut_for = FITS.get(name)
        if cut_for:
            # Their own head and neck on the body the clothes were draped on.
            other = mh.shape(BASE, PEOPLE[cut_for]) / 10.0
            neck = other[np.array(mh.rig()[0]["joints"][mh.rig()[0]["bones"]["neck01"]["head"]])].mean(0)[1]
            raw = mh.graft(BASE, raw, other, (neck - 0.010, neck + 0.045))
        soles = raw[BASE.verts("body"), 1].min()
        raw[:, 1] -= soles
        self.name = name
        self.seated = stance in SEATED
        self.stance = stance
        if self.seated:
            # The same body as standing; the hips are let down until the eyes are where the game has them.
            up = Body(name)
            scale = up.scale
            v = raw * scale
            rig = R.Rig(v)
            pose = dict(STANCE[stance])
            for s in R.SIDES:
                foot = np.array(pose["ankle." + s], float)
                pose["ankle." + s] = foot
            y = 0.0
            for _ in range(5):
                pose["move"] = np.array([0, y, 0.0]) - np.array([0, 0, rig.head["thigh.L"][2]])
                world = rig.solve(pose)
                now = rig.bend(world)
                y += EYES[stance] - now[np.r_[BASE.verts("helper-l-eye"), BASE.verts("helper-r-eye")], 1].mean()
            self.scale, self.rig, self.pose, self.world, self.v, self.flat = scale, rig, pose, world, now, v
            self.heads, self.tails = rig.joints(world)
            self.standing = up
            return
        scale = EYES[stance] / raw[BASE.verts("helper-l-eye"), 1].mean()
        if cut_for:
            scale = Body(cut_for).scale
        for _ in range(1 if cut_for else 4):
            v = raw * scale
            rig = R.Rig(v)
            pose = dict(STANCE[stance])
            leg = sum(np.linalg.norm(rig.head[a + ".L"] - rig.head[b + ".L"]) for a, b in (("shin", "thigh"), ("foot", "shin")))
            if "ankle.L" in pose and "sat" not in stance:
                # The hips come down until both legs reach the ground without being stretched.
                drop = []
                for s in R.SIDES:
                    hip, foot = rig.head["thigh." + s], np.array(pose["ankle." + s], float)
                    foot[1] = rig.head["foot." + s][1]
                    pose["ankle." + s] = foot
                    flat = np.hypot(hip[0] - foot[0], hip[2] - foot[2])
                    drop.append(np.sqrt((leg * soft_knees) ** 2 - flat ** 2) + foot[1] - hip[1])
                pose["move"] = np.array(pose.get("move", (0, 0, 0)), float) + np.array([0, min(drop), 0])
            world = rig.solve(pose)
            now = rig.bend(world)
            eyes = now[np.r_[BASE.verts("helper-l-eye"), BASE.verts("helper-r-eye")], 1].mean()
            if not cut_for:
                scale *= EYES[stance] / eyes
        self.scale, self.rig, self.pose, self.world, self.v = scale, rig, pose, world, now
        self.flat = v
        self.heads, self.tails = rig.joints(world)

    def eyes(self):
        return [self.v[BASE.verts("helper-%s-eye" % s)] for s in "lr"]


def normals(v, f):
    a, b, c, d = (v[f[:, i]] for i in range(4))
    n = np.cross(c - a, d - b)
    out = np.zeros_like(v)
    for i in range(4):
        np.add.at(out, f[:, i], n)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)
