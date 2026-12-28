"""A skeleton of sixty-four bones made out of MakeHuman's 163, and the stance each person stands in.

The stance is the skeleton's rest: cloth and skin are finished in it, so nothing is stretched while
somebody only stands there, which is most of the time.
"""
import numpy as np

import mh

SIDES = ("L", "R")
MERGE = {
    "hips": ["root", "spine05", "pelvis.L", "pelvis.R"], "spine": ["spine04", "spine03"],
    "chest": ["spine02", "breast.L", "breast.R"], "ribs": ["spine01"], "neck": ["neck01", "neck02"], "head": [],
}
PARENT = {"hips": None, "spine": "hips", "chest": "spine", "ribs": "chest", "neck": "ribs", "head": "neck"}
FIRST = {"hips": "spine05", "spine": "spine04", "chest": "spine02", "ribs": "spine01", "neck": "neck01", "head": "neck03"}
LAST = {"hips": "spine05", "spine": "spine03", "chest": "spine02", "ribs": "spine01", "neck": "neck02", "head": "head"}
for _s in SIDES:
    for new, old, parent in (("clavicle", ["clavicle", "shoulder01"], "ribs"), ("upperarm", ["upperarm01", "upperarm02"], "clavicle"),
                             ("forearm", ["lowerarm01"], "upperarm"), ("twist", ["lowerarm02"], "forearm"),
                             ("hand", ["wrist", "metacarpal1", "metacarpal2", "metacarpal3", "metacarpal4"], "twist"),
                             ("thigh", ["upperleg01", "upperleg02"], "hips"), ("shin", ["lowerleg01", "lowerleg02"], "thigh"),
                             ("foot", ["foot"], "shin"), ("toes", ["toe%d-%d" % (a, b) for a in range(1, 6) for b in range(1, 4) if (a, b) != (1, 3)], "foot")):
        n = "%s.%s" % (new, _s)
        MERGE[n] = ["%s.%s" % (o, _s) for o in old]
        PARENT[n] = parent if parent in ("ribs", "hips") else "%s.%s" % (parent, _s)
        FIRST[n], LAST[n] = MERGE[n][0], MERGE[n][-1] if new not in ("hand", "toes") else MERGE[n][0]
    for a in range(1, 6):
        for b in range(1, 4):
            n = "f%d%d.%s" % (a, b, _s)
            MERGE[n] = ["finger%d-%d.%s" % (a, b, _s)]
            PARENT[n] = "hand.%s" % _s if b == 1 else "f%d%d.%s" % (a, b - 1, _s)
            FIRST[n] = LAST[n] = MERGE[n][0]
    MERGE["eye.%s" % _s] = ["eye.%s" % _s]
    PARENT["eye.%s" % _s] = "head"
    FIRST["eye.%s" % _s] = LAST["eye.%s" % _s] = "eye.%s" % _s
ORDER = []
while len(ORDER) < len(PARENT):
    for n, p in PARENT.items():
        if n not in ORDER and (p is None or p in ORDER):
            ORDER.append(n)


def turn(axis, degrees):
    a = np.array(axis, float)
    a /= np.linalg.norm(a)
    t = np.radians(degrees)
    k = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(t) * k + (1 - np.cos(t)) * k @ k


def euler(e):
    """Down/up about X, left/right about Y, tilt about Z, in degrees, as the person would feel them."""
    return turn((0, 1, 0), e[1]) @ turn((1, 0, 0), e[0]) @ turn((0, 0, 1), e[2])


def align(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    c = np.cross(a, b)
    s = np.linalg.norm(c)
    if s < 1e-8:
        return np.eye(3)
    return turn(c, np.degrees(np.arctan2(s, a @ b)))


def frame(way, normal):
    """Columns: way, normal (made square to it), their cross."""
    x = way / np.linalg.norm(way)
    y = normal - x * (normal @ x)
    y /= np.linalg.norm(y)
    return np.stack([x, y, np.cross(x, y)], 1)


class Rig:
    def __init__(self, v):
        """v: the unposed body, in metres."""
        spec, weights = mh.rig()
        joint = {k: v[np.array(ix)].mean(0) for k, ix in spec["joints"].items()}
        bone = spec["bones"]
        self.names = ORDER
        self.index = {n: i for i, n in enumerate(ORDER)}
        self.head = {n: joint[bone[FIRST[n]]["head"]] for n in ORDER}
        self.tail = {n: joint[bone[LAST[n]]["tail"]] for n in ORDER}
        for s in SIDES:
            # The knuckle of the middle finger is where a hand points.
            self.tail["hand." + s] = joint[bone["finger3-1." + s]["head"]]
            self.tail["toes." + s] = joint[bone["toe2-3." + s]["tail"]]
        self.w = np.zeros((len(v), len(ORDER)))
        owner = {o: n for n, os in MERGE.items() for o in os}
        for old, pairs in weights.items():
            i = self.index[owner.get(old, "head")]
            for at, w in pairs:
                self.w[int(at), i] += w
        total = self.w.sum(1, keepdims=True)
        self.w = np.where(total > 0, self.w / np.maximum(total, 1e-9), 0)
        self.v = v
        # Palm normals and the finger ways of the unposed hand.
        self.hand_frame = {}
        for s in SIDES:
            way = self.head["f31." + s] - self.head["hand." + s]
            across = self.head["f21." + s] - self.head["f51." + s]
            palm = np.cross(way, across) * (1 if s == "L" else -1)
            # MakeHuman's palms look down and forward; make sure of the sign with the curl of the fingers.
            tip = self.tail["f33." + s] - self.head["f31." + s]
            if palm @ (tip - way * (tip @ way) / (way @ way)) < 0:
                palm = -palm
            self.hand_frame[s] = frame(way, palm)

    def solve(self, pose):
        """pose: see STANCE. Returns a 4x4 for each bone that takes the unposed body to the posed one."""
        local = {n: np.eye(3) for n in ORDER}
        for n in ("hips", "spine", "chest", "ribs", "neck", "head", "clavicle.L", "clavicle.R", "eye.L", "eye.R"):
            if n in pose:
                local[n] = euler(pose[n])
        for s in SIDES:
            mirror = 1 if s == "L" else -1
            curls = pose.get("fingers." + s, pose.get("fingers", {}))
            f = self.hand_frame[s]
            for a in range(1, 6):
                c = curls.get(a, curls.get("all", (18, 24, 14)))
                spread = c[3] if len(c) > 3 else 0.0
                for b in range(1, 4):
                    way = self.tail["f%d%d.%s" % (a, b, s)] - self.head["f%d%d.%s" % (a, b, s)]
                    if a == 1:
                        axis = np.cross(way, f[:, 1] * 0.55 + (self.head["f51." + s] - self.head["f21." + s]) / np.linalg.norm(self.head["f51." + s] - self.head["f21." + s]) * 0.85)
                    else:
                        axis = np.cross(way, f[:, 1])
                    r = turn(axis, c[b - 1])
                    if b == 1 and spread:
                        r = turn(f[:, 1], spread * mirror) @ r
                    local["f%d%d.%s" % (a, b, s)] = r
        world = {}

        def place(n):
            p = PARENT[n]
            up = world[p] if p else np.eye(4)
            m = np.eye(4)
            m[:3, :3] = local[n]
            m[:3, 3] = self.head[n] - local[n] @ self.head[n]
            if n == "hips":
                m[:3, 3] += np.array(pose.get("move", (0, 0, 0)))
            world[n] = up @ m

        for n in ORDER:
            kind, _, s = n.partition(".")
            if kind == "upperarm" and "wrist." + s in pose:
                self._reach(world, local, place, n, "forearm." + s, "hand." + s, np.array(pose["wrist." + s], float), np.array(pose["elbow." + s], float))
            elif kind == "thigh" and "ankle." + s in pose:
                self._reach(world, local, place, n, "shin." + s, "foot." + s, np.array(pose["ankle." + s], float), np.array(pose.get("knee." + s, (0.0, 0, 1)), float))
            elif kind == "forearm" and "wrist." + s in pose or kind == "shin" and "ankle." + s in pose:
                pass
            elif kind == "foot" and "ankle." + s in pose:
                # Flat on the ground, toes turned out.
                want = turn((0, 1, 0), pose.get("toe_out." + s, 0)) @ turn((1, 0, 0), pose.get("heel." + s, 0))
                if "sole." + s in pose:
                    # Somebody sitting on the ground: toe and upper side of the foot are given.
                    toe, up = (np.array(x, float) for x in pose["sole." + s])
                    zz = toe / np.linalg.norm(toe)
                    xx = np.cross(up, zz)
                    xx /= np.linalg.norm(xx)
                    want = np.stack([xx, np.cross(zz, xx), zz], 1)
                local[n] = world[PARENT[n]][:3, :3].T @ want
                place(n)
            elif kind == "twist" and "palm." + s in pose:
                way, palm = (np.array(x, float) for x in pose["palm." + s])
                want = frame(way, palm) @ self.hand_frame[s].T
                up = world[PARENT[n]][:3, :3]
                inner = up.T @ want
                # The forearm takes more than half of what the hand turns about its length.
                axis = self.head["hand." + s] - self.head["twist." + s]
                axis /= np.linalg.norm(axis)
                q = np.array([inner[2, 1] - inner[1, 2], inner[0, 2] - inner[2, 0], inner[1, 0] - inner[0, 1]])
                w = 1 + np.trace(inner)
                about = np.degrees(2 * np.arctan2(q @ axis, w))
                about = (about + 180) % 360 - 180
                local[n] = turn(axis, about * 0.62)
                place(n)
                local["hand." + s] = world[n][:3, :3].T @ want
            else:
                place(n)
        return world

    def _reach(self, world, local, place, upper, lower, end, goal, pole):
        up = world[PARENT[upper]]
        a = up[:3, :3] @ self.head[upper] + up[:3, 3]
        b = up[:3, :3] @ self.head[lower] + up[:3, 3]
        c = up[:3, :3] @ self.head[end] + up[:3, 3]
        la, lb = np.linalg.norm(b - a), np.linalg.norm(c - b)
        way = goal - a
        d = np.clip(np.linalg.norm(way), abs(la - lb) + 1e-4, (la + lb) * 0.9995)
        way /= np.linalg.norm(way)
        side = pole - way * (pole @ way)
        side /= np.linalg.norm(side)
        x = (la * la - lb * lb + d * d) / (2 * d)
        knee = a + way * x + side * np.sqrt(max(la * la - x * x, 0))
        r1 = align(b - a, knee - a)
        local[upper] = up[:3, :3].T @ r1 @ up[:3, :3]
        place(upper)
        m = world[upper]
        b2 = m[:3, :3] @ self.head[lower] + m[:3, 3]
        c2 = m[:3, :3] @ self.head[end] + m[:3, 3]
        r2 = align(c2 - b2, a + way * d - b2)
        local[lower] = m[:3, :3].T @ r2 @ m[:3, :3]
        place(lower)

    def bend(self, world, v=None, w=None):
        v = self.v if v is None else v
        w = self.w if w is None else w
        m = np.stack([world[n] for n in ORDER])
        m = np.einsum("vb,bij->vij", w, m)
        return np.einsum("vij,vj->vi", m[:, :3, :3], v) + m[:, :3, 3]

    def joints(self, world):
        h = {n: world[n][:3, :3] @ self.head[n] + world[n][:3, 3] for n in ORDER}
        t = {n: world[n][:3, :3] @ self.tail[n] + world[n][:3, 3] for n in ORDER}
        return h, t


def t_pose(rig):
    """Arms straight out, legs a little apart: how a garment is put on before it is let go."""
    pose = {}
    for s in SIDES:
        k = 1 if s == "L" else -1
        sh = rig.head["upperarm." + s]
        reach = np.linalg.norm(rig.head["forearm." + s] - sh) + np.linalg.norm(rig.head["hand." + s] - rig.head["forearm." + s])
        pose["wrist." + s] = sh + np.array([k * reach * 0.998, -0.02 * reach, 0.0])
        pose["elbow." + s] = (0, -0.2, -1)
        pose["palm." + s] = ((k, 0, 0), (0, -1, 0.2))
        pose["fingers"] = {"all": (6, 8, 6)}
    return pose
