"""The same people for a browser and a telephone: a fifth of the triangles, five surfaces, two small pictures each.

python3 lighten.py SOURCE OUT who ...     SOURCE holds the .blend files that assemble.py wrote.

What a small screen cannot show is worked into the corners of the mesh instead: the tone of plain cloth, the dust on a hem,
how open a fold lies to the sky. The skeleton (but for its fingers), its movements, and the ten shapes of the face stay what they are, so that
scripts/cast treats both kinds alike. Whatever is left out goes by area, never from the face, the hands or the outline first.

COLOR.rgb  what the surface gives back, sRGB, shade of the folds included      COLOR.a  how freely it hangs
UV2.x      metres to a woven border, 1 where there is none                      UV2.y    1 for cloth, which can be dyed
"""
import sys
import time
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PRINTS = ("sprig", "check", "dots", "stripe", "bud", "vine", "rib")
# Triangles each kind of thing may keep.
SHARE = {"skin": 2500, "tunic": 1500, "legs": 760, "wrap": 760, "over": 1700, "turban": 900, "limb": 1900, "comb": 900, "eye": 400, "leather": 260, "garment": 300, "ribbon": 60, "stick": 60, "steel": 150}
CARDS = {"hair": 0.36, "brow": 0.5}


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c > 0.0031308, 1.055 * c ** (1 / 2.4) - 0.055, c * 12.92)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Bit:
    """What one material covers of one object, with all its vertices know."""

    def __init__(self, ob, slot):
        me = ob.data
        name = me.materials[slot].name
        self.name, self.stuff, self.place = name, name.split(".")[0], name.split(".")[1] if "." in name else ""
        base = me.materials[slot].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
        self.tint = srgb(np.array(base[:3]))
        polys = [p for p in me.polygons if p.material_index == slot]
        ids = np.unique([i for p in polys for i in p.vertices])
        new = {int(i): n for n, i in enumerate(ids)}
        self.v = np.array([me.vertices[int(i)].co[:] for i in ids])
        corner = np.empty(len(me.loops) * 3)
        me.corner_normals.foreach_get("vector", corner)
        corner = corner.reshape(-1, 3)
        self.n = np.zeros_like(self.v)
        self.f, self.uv, border = [], [], np.ones(len(ids))
        uv, edge = me.uv_layers[0].data, me.uv_layers[1].data if len(me.uv_layers) > 1 else None
        for p in polys:
            self.f.append([new[i] for i in p.vertices])
            self.uv.append([uv[k].uv[:] for k in p.loop_indices])
            for i, k in zip(p.vertices, p.loop_indices):
                self.n[new[i]] += corner[k]
                if edge is not None:
                    border[new[i]] = min(border[new[i]], edge[k].uv[0])
        self.n /= np.maximum(np.linalg.norm(self.n, axis=1, keepdims=True), 1e-9)
        self.border = border
        colour = np.empty(len(me.vertices) * 4)
        me.color_attributes[0].data.foreach_get("color", colour)
        self.c = colour.reshape(-1, 4)[ids]
        self.groups = [g.name for g in ob.vertex_groups]
        self.w = np.zeros((len(ids), len(self.groups)))
        for n, i in enumerate(ids):
            for g in me.vertices[int(i)].groups:
                self.w[n, g.group] = g.weight
        for i, g in enumerate(self.groups):
            hand = "hand." + g[-1]
            if len(g) == 5 and g[0] == "f" and g[1:3].isdigit() and hand in self.groups:
                self.w[:, self.groups.index(hand)] += self.w[:, i]
                self.w[:, i] = 0
        self.shapes = {}
        if me.shape_keys:
            keys = me.shape_keys.key_blocks
            for k in keys[1:]:
                a = np.array([k.data[int(i)].co[:] for i in ids])
                self.shapes[k.name] = a - self.v

    def bake(self):
        """The colour a small screen sees."""
        c, up = self.c, self.v[:, 2]
        cloth = self.place in ("tunic", "legs", "wrap", "over", "turban", "garment")
        if self.stuff == "limb":
            rgb, open_, loose = c[:, :3].copy(), c[:, 3], np.zeros(len(c))
            rgb *= np.array([0.74, 0.50, 0.40]) ** (1 / 2.2) * (1 - step(0, 0.85, open_))[:, None] + step(0, 0.85, open_)[:, None]
        elif self.stuff == "leather":
            rgb, open_, loose = c[:, :3].copy(), c[:, 3], np.zeros(len(c))
            rgb *= (0.7 + 0.3 * open_)[:, None]
        else:
            plain = {"khaddar": 0.90, "mulmul": 0.90, "comb": 0.62, "hair": 0.86, "brow": 0.86}.get(self.stuff, 1.0)
            known = {"bone": (0.80, 0.74, 0.62), "wood": (0.30, 0.17, 0.10), "steel": (0.42, 0.40, 0.37), "brow": (0.055, 0.042, 0.036)}
            tint = np.array(known.get(self.stuff, self.tint))
            if self.stuff in PRINTS:
                tint = self.tint
            lin = np.where(tint > 0.04, ((tint + 0.055) / 1.055) ** 2.4, tint / 12.92)
            rgb = lin[None] * (plain ** 2.2) * c[:, :1]
            if cloth:
                dust = 0.24 * step(0.55, 0.02, up) * (self.place != "turban")
                rgb = rgb * (1 - dust[:, None]) + (np.array([0.45, 0.33, 0.21]) ** 2.2 * (0.5 + 0.5 * c[:, :1])) * dust[:, None]
                deep = step(0, 0.9, c[:, 1])[:, None]
                rgb = rgb * (np.array([0.62, 0.49, 0.38]) * (1 - deep) + deep)
            else:
                rgb = rgb * (0.45 + 0.55 * step(0, 0.8, c[:, 1]))[:, None]
            rgb = srgb(rgb)
            loose = c[:, 3] if cloth and self.place != "turban" else np.zeros(len(c))
        self.rgba = np.concatenate([np.clip(rgb, 0, 1), np.clip(loose, 0, 1)[:, None]], 1)
        self.uv2 = np.stack([self.border, np.full(len(self.v), 1.0 if cloth else 0.0)], 1)
        if self.name == "skin":
            # The head keeps its picture; its own shade goes along with it.
            self.rgba = np.concatenate([np.tile(c[:, :1], (1, 1)), c[:, 1:2], np.zeros((len(c), 1)), np.zeros((len(c), 1))], 1)

    def cards(self, share):
        """Every so many strands of hair, each a little broader for those that went."""
        n = len(self.v)
        root = np.arange(n)
        for _ in range(12):
            for q in self.f:
                m = root[q].min()
                root[q] = m
        names = np.unique(root)
        rng = np.random.default_rng(7)
        keep = set(rng.choice(names, max(1, int(len(names) * share)), replace=False).tolist())
        grow = min(1.0 / np.sqrt(share), 1.75)
        v = self.v.copy()
        for q, t in zip(self.f, self.uv):
            if root[q[0]] not in keep or len(q) != 4:
                continue
            # Across a card u runs; pull its two edges apart about their middle.
            t = np.array(t)
            for a in range(4):
                for b in range(a + 1, 4):
                    if abs(t[a, 1] - t[b, 1]) < 1e-4 and abs(t[a, 0] - t[b, 0]) > 0.05:
                        mid = (self.v[q[a]] + self.v[q[b]]) / 2
                        v[q[a]], v[q[b]] = mid + (self.v[q[a]] - mid) * grow, mid + (self.v[q[b]] - mid) * grow
        on = [k for k, q in enumerate(self.f) if root[q[0]] in keep]
        used = np.unique([i for k in on for i in self.f[k]])
        new = {int(i): n for n, i in enumerate(used)}
        self.f, self.uv = [[new[i] for i in self.f[k]] for k in on], [self.uv[k] for k in on]
        self.v = v[used]
        for what in ("n", "rgba", "uv2", "w"):
            setattr(self, what, getattr(self, what)[used])

    def fewer(self, limit):
        many = sum(len(q) - 2 for q in self.f)
        if many <= limit:
            return
        me = bpy.data.meshes.new("t")
        me.from_pydata(self.v.tolist(), [], self.f)
        me.uv_layers.new(name="a").data.foreach_set("uv", np.array([x for t in self.uv for x in t], float).ravel())
        ob = bpy.data.objects.new("t", me)
        bpy.context.scene.collection.objects.link(ob)
        if self.name == "skin":
            # Eyes, nose and mouth keep three times the points that neck and scalp do.
            g = ob.vertex_groups.new(name="free")
            moves = np.max([np.linalg.norm(d, axis=1) for d in self.shapes.values()], axis=0) if self.shapes else np.zeros(len(self.v))
            for i, m in enumerate(moves):
                g.add([i], float(1.0 - 0.86 * min(1.0, m / 0.0016)), "REPLACE")
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = limit / many
        if self.name == "skin":
            m.vertex_group, m.vertex_group_factor = "free", 1.0
        done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        v = np.array([x.co[:] for x in done.vertices])
        layer = done.uv_layers[0].data
        f = [list(p.vertices) for p in done.polygons]
        uv = [[layer[k].uv[:] for k in p.loop_indices] for p in done.polygons]
        # Everything else is read off the full surface at the nearest place on it.
        tri = [t for q in self.f for t in ([q[0], q[k], q[k + 1]] for k in range(1, len(q) - 1))]
        tree = BVHTree.FromPolygons([Vector(x) for x in self.v], tri)
        out = {k: [] for k in ("n", "rgba", "uv2", "w")}
        moved = {k: [] for k in self.shapes}
        for x in v:
            p, _, i, _ = tree.find_nearest(Vector(x))
            a, b, c = (self.v[j] for j in tri[i])
            e, d, r = b - a, c - a, np.array(p) - a
            g = np.array([[e @ e, e @ d], [e @ d, d @ d]])
            try:
                s, t = np.linalg.solve(g, [r @ e, r @ d])
            except np.linalg.LinAlgError:
                s, t = 1 / 3, 1 / 3
            mix = np.clip([1 - s - t, s, t], 0, 1)
            mix /= mix.sum()
            for k in out:
                out[k].append((getattr(self, k)[tri[i]] * mix[:, None]).sum(0))
            for k in moved:
                moved[k].append((self.shapes[k][tri[i]] * mix[:, None]).sum(0))
        for k in out:
            setattr(self, k, np.array(out[k]))
        self.shapes = {k: np.array(d) for k, d in moved.items()}
        self.n /= np.maximum(np.linalg.norm(self.n, axis=1, keepdims=True), 1e-9)
        self.v, self.f, self.uv = v, f, uv
        bpy.data.objects.remove(ob)


def grid(x, steps):
    return np.round(np.array(x, float) * steps) / steps


def made(name, bits, arm, called):
    """One object of several surfaces; bits that share a name of surface are joined."""
    # Numbers that end sooner pack smaller. An eighth of a millimetre on the body, a sixteenth in the movement of a lip, and
    # what moves less than that does not move.
    v = grid(np.concatenate([b.v for b in bits]), 8192)
    me = bpy.data.meshes.new(name)
    f, uv, uv2, mats, at = [], [], [], [], 0
    slots = []
    for b in bits:
        if b.surface not in slots:
            slots.append(b.surface)
        for q, t in zip(b.f, b.uv):
            f.append([i + at for i in q])
            uv += list(t)
            uv2 += [b.uv2[i].tolist() for i in q]
            mats.append(slots.index(b.surface))
        at += len(b.v)
    me.from_pydata(v.tolist(), [], f)
    for s in slots:
        m = bpy.data.materials.get(s) or bpy.data.materials.new(s)
        m.use_nodes = True
        m.use_backface_culling = s.startswith(("skin", "eye"))
        me.materials.append(m)
    me.polygons.foreach_set("material_index", mats)
    me.polygons.foreach_set("use_smooth", [True] * len(f))
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", grid(uv, 8192).ravel())
    me.uv_layers.new(name="Border").data.foreach_set("uv", grid(uv2, 1024).ravel())
    layer = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", np.concatenate([b.rgba for b in bits]).ravel())
    me.color_attributes.active_color = layer
    me.normals_split_custom_set_from_vertices(np.concatenate([b.n for b in bits]).tolist())
    ob = bpy.data.objects.new(called, me)
    bpy.context.scene.collection.objects.link(ob)
    at = 0
    for b in bits:
        order = np.argsort(-b.w, axis=1)[:, :4]
        top = np.take_along_axis(b.w, order, 1)
        top = np.where(top < 0.03, 0, top)
        top /= np.maximum(top.sum(1, keepdims=True), 1e-9)
        rows = {}
        for i in range(len(b.v)):
            for g, x in zip(order[i], top[i]):
                if x > 0:
                    rows.setdefault(b.groups[int(g)], []).append((at + i, float(x)))
        for g, pairs in rows.items():
            group = ob.vertex_groups.get(g) or ob.vertex_groups.new(name=g)
            for i, x in pairs:
                group.add([i], x, "REPLACE")
        at += len(b.v)
    if len(bits) == 1 and bits[0].shapes:
        ob.shape_key_add(name="Basis")
        for k, d in bits[0].shapes.items():
            s = ob.shape_key_add(name=k)
            s.data.foreach_set("co", (v + grid(d, 16384)).ravel())
    ob.parent = arm
    ob.modifiers.new("Skeleton", "ARMATURE").object = arm
    return ob


def light(source, out, who):
    t0 = time.time()
    bpy.ops.wm.open_mainfile(filepath=str(Path(source) / (who + ".blend")))
    arm = bpy.data.objects["Skeleton"]
    # A finger is a pixel wide there. Hands keep the shape they rest in, and half of the bones go; three knuckles stay, because
    # bearing.gd and palm.gd measure a hand by them.
    folded = {b.name: "hand." + b.name[-1] for b in arm.data.bones if len(b.name) == 5 and b.name[0] == "f" and b.name[1:3].isdigit()}
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for b in list(arm.data.edit_bones):
        if b.name in folded and not b.name.startswith(("f21", "f31", "f51")):
            arm.data.edit_bones.remove(b)
    bpy.ops.object.mode_set(mode="OBJECT")
    for action in bpy.data.actions:
        for layer in action.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    for c in list(bag.fcurves):
                        if any('"%s"' % n in c.data_path for n in folded):
                            bag.fcurves.remove(c)
    total = {}
    for name in ("Face", "Figure", "Shoes", "Garment", "Lashes"):
        ob = bpy.data.objects.get(name)
        if ob is None:
            continue
        ob.name = "old"
        if name == "Lashes":
            bpy.data.objects.remove(ob)
            continue
        bits = []
        for slot in range(len(ob.data.materials)):
            b = Bit(ob, slot)
            if not b.f or b.stuff in ("bone", "bangle", "bangle2"):
                continue
            b.bake()
            if b.stuff in CARDS:
                b.cards(CARDS[b.stuff])
            else:
                b.fewer(SHARE.get(b.place) or SHARE.get(b.stuff) or 300)
            b.surface = "skin" if b.stuff == "skin" else "eye" if b.stuff == "eye" else "strands" if b.stuff in CARDS else "print." + b.stuff if b.stuff in PRINTS else "plain"
            if name == "Garment":
                b.surface = "plain"
            bits.append(b)
        made(name + "Mesh", bits, arm, name)
        total[name] = sum(len(q) - 2 for b in bits for q in b.f)
        bpy.data.objects.remove(ob)
    bpy.context.scene.render.fps = 20
    bpy.ops.export_scene.gltf(filepath=str(Path(out) / (who + ".glb")), export_format="GLB", export_animations=True, export_animation_mode="ACTIONS", export_skins=True, export_morph=True,
                              export_morph_normal=False, export_tangents=False, export_materials="EXPORT", export_image_format="NONE", export_yup=True, export_frame_step=3,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_force_sampling=True,
                              export_optimize_animation_size=True, export_def_bones=False, export_rest_position_armature=True)
    print(who, "light", total, sum(total.values()), "triangles", round((Path(out) / (who + ".glb")).stat().st_size / 1e3), "KB", round(time.time() - t0, 1), "s", flush=True)


if __name__ == "__main__":
    Path(sys.argv[2]).mkdir(parents=True, exist_ok=True)
    for who in sys.argv[3:]:
        light(sys.argv[1], sys.argv[2], who)
