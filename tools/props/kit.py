"""Shapes, materials, baking and LODs for the props. Run through build.py with Blender's Python module
(pip install bpy==5.3.0). Lengths are metres. Blender's -Y is the front, which Godot sees as +Z.

Every shape is made of points computed here and every picture is computed by patterns.py or baked from
the materials below. No scan, photograph, downloaded mesh or texture goes in."""
import math

import bpy  # before bmesh, which comes with it
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from scipy.ndimage import distance_transform_edt

TAU = math.tau
# Inside things, where it is dark.
UNSEEN = ("dark", "hollow")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.use_denoising = False
    s.view_settings.view_transform = "Standard"


def rot(x=0.0, y=0.0, z=0.0):
    return Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")


def at(x=0.0, y=0.0, z=0.0, rx=0.0, ry=0.0, rz=0.0, k=1.0):
    return Matrix.Translation((x, y, z)) @ rot(rx, ry, rz) @ Matrix.Scale(k, 4)


class Shape:
    """One prop: faces with a material, and texture coordinates in metres, so that every surface gets
    the same number of texels per metre until pack() makes room for small things."""

    def __init__(self, seed=1):
        self.v, self.f, self.uv, self.m = [], [], [], []
        self.cloth = []
        self.mats = []
        self.rng = np.random.default_rng(seed)
        self.here = Matrix.Identity(4)
        self._shift = 0.0

    # Texture islands are laid out side by side here; pack() moves them.
    def _island(self, width):
        x = self._shift
        self._shift += width + 0.02
        return x

    def _slot(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def add(self, points, faces, uvs, mat, cloth=None):
        base = len(self.v)
        cloth = cloth or uvs
        self.v += [tuple(self.here @ Vector(p)) for p in points]
        slot = self._slot(mat)
        flip = self.here.to_3x3().determinant() < 0
        for face, uv, cl in zip(faces, uvs, cloth):
            if flip:
                face, uv, cl = face[::-1], uv[::-1], cl[::-1]
            self.cloth.append(cl)
            self.f.append([base + i for i in face])
            self.uv.append(uv)
            self.m.append(slot)

    def grid(self, rows, mat, wrap=False, uvs=None, cloth=None):
        """Points in rows (seen from the side where rows run up and points run right)."""
        rows = np.asarray(rows, dtype=float)
        h, w = rows.shape[:2]
        if uvs is None:
            du = np.zeros((h, w)); dv = np.zeros((h, w))
            du[:, 1:] = np.cumsum(np.linalg.norm(np.diff(rows, axis=1), axis=2), axis=1)
            dv[1:, :] = np.cumsum(np.linalg.norm(np.diff(rows, axis=0), axis=2), axis=0)
            # Straight columns, so that weave and grain stay square.
            du = np.repeat(du.mean(axis=0)[None, :], h, 0); dv = np.repeat(dv.mean(axis=1)[:, None], w, 1)
        else:
            du, dv = uvs
        x0 = self._island(float(du.max() - du.min())) - float(du.min())
        faces, uv, cl = [], [], []
        cols = w - 1 if not wrap else w - 1
        ring = w - 1  # with wrap, the last column repeats the first
        for j in range(h - 1):
            for i in range(cols):
                a, b, c, d = (j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)
                ids = [p[0] * w + (p[1] % ring if wrap else p[1]) for p in (a, b, c, d)]
                faces.append(ids)
                uv.append([(x0 + du[p], dv[p]) for p in (a, b, c, d)])
                cl.append([(cloth[0][p], cloth[1][p]) if cloth is not None else (du[p], dv[p]) for p in (a, b, c, d)])
        self.add(rows.reshape(-1, 3), faces, uv, mat, cl)

    def sheet(self, rows, mat, thick=0.0015, back=None, wrap=False, cloth=None):
        """Cloth with two sides and a hem. `rows` is the front."""
        r = np.asarray(rows, dtype=float)
        du = np.gradient(r, axis=1); dv = np.gradient(r, axis=0)
        n = np.cross(du, dv); n /= np.maximum(np.linalg.norm(n, axis=2), 1e-9)[..., None]
        b = r - n * thick
        self.grid(r, mat, wrap, cloth=cloth)
        flip = None if cloth is None else (cloth[0][:, ::-1], cloth[1][:, ::-1])
        self.grid(b[:, ::-1], back or mat, wrap, cloth=flip)
        self.grid(np.stack([r[-1], b[-1]]), mat, wrap)
        self.grid(np.stack([b[0], r[0]]), mat, wrap)
        if not wrap:
            self.grid(np.stack([b[:, -1], r[:, -1]], 1)[:, ::-1], mat)
            self.grid(np.stack([r[:, 0], b[:, 0]], 1)[:, ::-1], mat)

    def lathe(self, profile, mat, seg=28, place=None, dents=None):
        """A turned shape round Z. `profile` runs [radius, height] from the foot up and round to the inside."""
        keep = self.here
        if place is not None:
            self.here = self.here @ place
        prof = [tuple(p) for p in profile]
        kinds = ["flat" if abs(b[1] - a[1]) < 0.55 * abs(b[0] - a[0]) else "wall" for a, b in zip(prof, prof[1:])]
        k = 0
        while k < len(kinds):
            e = k
            while e + 1 < len(kinds) and kinds[e + 1] == kinds[k]:
                e += 1
            part = prof[k:e + 2]
            pts, uv_u, uv_v = [], [], []
            r_top = max(p[0] for p in part)
            run = 0.0
            for n, (r, z) in enumerate(part):
                if n:
                    run += math.dist(part[n - 1], part[n])
                row, us, vs = [], [], []
                for i in range(seg + 1):
                    t = TAU * i / seg
                    rr = r if dents is None else r * (1.0 + dents(t, z))
                    row.append((math.cos(t) * rr, math.sin(t) * rr, z))
                    if kinds[k] == "flat":
                        us.append(r_top + math.cos(t) * max(r, 1e-5)); vs.append(r_top + math.sin(t) * max(r, 1e-5))
                    else:
                        us.append(t * r_top); vs.append(run)
                pts.append(row); uv_u.append(us); uv_v.append(vs)
            self.grid(pts, mat, wrap=True, uvs=(np.array(uv_u), np.array(uv_v)))
            k = e + 1
        self.here = keep

    def tube(self, path, radius, mat, sides=8, closed=False, squash=1.0, up=None, fine=1):
        """A round bar along `path`; `radius` is one number or one for each point. With `fine` above 1 it
        runs in a curve through the points, in that many steps from each to the next."""
        rad = [radius] * len(path) if np.isscalar(radius) else list(radius)
        if fine > 1:
            path, rad = curve(path, rad, fine, closed)
        p = [Vector(q) for q in path]
        n = len(p)
        rows = []
        side = None
        for k in range(n):
            a = p[(k - 1) % n] if closed else p[max(k - 1, 0)]
            b = p[(k + 1) % n] if closed else p[min(k + 1, n - 1)]
            t = (b - a).normalized()
            if side is None:
                ref = Vector(up) if up is not None else (Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0)))
                side = t.cross(ref).normalized()
            side = (side - t * side.dot(t)).normalized()
            other = t.cross(side)
            rows.append([tuple(p[k] + side * math.cos(TAU * i / sides) * rad[k] + other * math.sin(TAU * i / sides) * rad[k] * squash) for i in range(sides + 1)])
        if closed:
            rows.append(rows[0])
        self.grid(np.array(rows), mat, wrap=True)
        if not closed:
            for end in (0, n - 1):
                ring = rows[end][:-1]
                out = (p[0] - p[1]) if end == 0 else (p[-1] - p[-2])
                self.poly(ring, mat, out)

    def poly(self, ring, mat, out):
        """A flat face with its front towards `out`."""
        ring = [Vector(q) for q in ring]
        out = Vector(out).normalized()
        normal = sum(((ring[i] - ring[0]).cross(ring[(i + 1) % len(ring)] - ring[0]) for i in range(1, len(ring))), Vector())
        if normal.dot(out) < 0:
            ring = ring[::-1]
        u = (ring[1] - ring[0]).normalized(); w = out.cross(u)
        flat = [((q - ring[0]).dot(u), (q - ring[0]).dot(w)) for q in ring]
        lo = min(q[0] for q in flat); hi = max(q[0] for q in flat)
        x0 = self._island(hi - lo) - lo
        self.add([tuple(q) for q in ring], [list(range(len(ring)))], [[(x0 + a, b) for a, b in flat]], mat)

    def slab(self, outline, thick, mat, bevel=0.003, side=None, place=None, back=True):
        """A board cut to `outline` (x, z), its front at y = -thick/2, edges eased by `bevel`."""
        keep = self.here
        if place is not None:
            self.here = self.here @ place
        o = np.asarray(outline, dtype=float)
        n = len(o)
        area = 0.5 * float(np.sum(o[:, 0] * np.roll(o[:, 1], -1) - np.roll(o[:, 0], -1) * o[:, 1]))
        assert area > 0, "an outline runs counter-clockwise, seen from the front"
        prev, nxt = np.roll(o, 1, 0), np.roll(o, -1, 0)
        d1 = o - prev; d2 = nxt - o
        d1 /= np.linalg.norm(d1, axis=1)[:, None]; d2 /= np.linalg.norm(d2, axis=1)[:, None]
        nrm = np.stack([d1[:, 1] + d2[:, 1], -(d1[:, 0] + d2[:, 0])], 1)
        nrm /= np.maximum(np.linalg.norm(nrm, axis=1), 1e-6)[:, None]
        miter = 1.0 / np.maximum((nrm * np.stack([d1[:, 1], -d1[:, 0]], 1)).sum(1), 0.4)
        inner = o - nrm * bevel * miter[:, None]
        half = thick * 0.5
        front = [(x, -half, z) for x, z in inner]
        behind = [(x, half, z) for x, z in inner]
        self.poly(front, mat, (0, -1, 0))
        if back:
            self.poly(behind, mat, (0, 1, 0))
        ring = list(range(n)) + [0]
        rows = []
        for pts, y in ((inner, half), (o, half - bevel), (o, -half + bevel), (inner, -half)):
            rows.append([(pts[i][0], y, pts[i][1]) for i in ring])
        self.grid(np.array(rows), side or mat, wrap=True)
        self.here = keep

    def box(self, size, mat, place=None, bevel=0.003, side=None, back=True):
        x, y, z = size[0] * 0.5, size[1], size[2] * 0.5
        # The long way round decides which faces are the board's front.
        self.slab([(-x, -z), (x, -z), (x, z), (-x, z)], y, mat, min(bevel, min(size) * 0.3), side, place, back)

    def build(self, name, smooth=38.0):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.v, [], self.f)
        layer = me.uv_layers.new(name="UVMap")
        room = [0.10 if self.mats[m] in UNSEEN else 1.0 for m in self.m]
        flat = np.array([(c[0] * k, c[1] * k) for face, k in zip(self.uv, room) for c in face], dtype=np.float32)
        layer.data.foreach_set("uv", flat.ravel())
        second = me.uv_layers.new(name="Cloth")
        second.data.foreach_set("uv", np.array([c for face in self.cloth for c in face], dtype=np.float32).ravel())
        for m in self.mats:
            me.materials.append(bpy.data.materials[m])
        me.polygons.foreach_set("material_index", self.m)
        me.validate(verbose=False)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-7)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="BEAUTY")
        bm.to_mesh(me); bm.free()
        soften(ob, smooth)
        return ob


def curve(path, rad, fine, closed):
    """A Catmull-Rom curve through the points."""
    a = np.concatenate([np.asarray(path, dtype=float), np.asarray(rad, dtype=float)[:, None]], 1)
    n = len(a); out = []
    for k in range(n if closed else n - 1):
        p0, p1, p2, p3 = (a[(k + d) % n] if closed else a[min(max(k + d, 0), n - 1)] for d in (-1, 0, 1, 2))
        for i in range(fine):
            t = i / fine
            out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    if not closed:
        out.append(a[-1])
    out = np.array(out)
    return out[:, :3], out[:, 3]


def soften(ob, angle):
    me = ob.data
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.set_sharp_from_angle(angle=math.radians(angle))
    me.update()


def tris(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


# ------------------------------------------------------------------ materials

DUST = (0.640, 0.485, 0.310)  # the game's own dust, from surface.gdshader


class Nodes:
    """A thin hand for writing node trees."""

    def __init__(self, tree):
        self.t = tree

    def new(self, kind, **sets):
        n = self.t.nodes.new(kind)
        for key, value in sets.items():
            if key.startswith("i_"):
                sock = n.inputs[int(key[2:])] if key[2:].isdigit() else n.inputs[key[2:].replace("_", " ")]
                self.put(sock, value)
            else:
                setattr(n, key, value)
        return n

    def put(self, sock, value):
        if isinstance(value, bpy.types.NodeSocket):
            self.t.links.new(value, sock)
        elif isinstance(value, (tuple, list)) and len(value) == 3 and sock.type == "RGBA":
            sock.default_value = (*value, 1.0)
        else:
            sock.default_value = value

    def math(self, op, a, b=0.0, c=0.0, clamp=False):
        n = self.new("ShaderNodeMath", operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b, c)):
            self.put(n.inputs[i], v)
        return n.outputs[0]

    def step(self, x, lo, hi):
        n = self.new("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        self.put(n.inputs["Value"], x); n.inputs["From Min"].default_value = lo; n.inputs["From Max"].default_value = hi
        return n.outputs["Result"]

    def mix(self, a, b, k, mode="MIX"):
        n = self.new("ShaderNodeMix", data_type="RGBA", blend_type=mode, clamp_factor=True)
        self.put(n.inputs[0], k); self.put(n.inputs[6], a); self.put(n.inputs[7], b)
        return n.outputs[2]

    def noise(self, where, scale, detail=4.0, rough=0.55, stretch=None):
        if stretch is not None:
            m = self.new("ShaderNodeMapping"); self.put(m.inputs["Vector"], where); m.inputs["Scale"].default_value = stretch
            where = m.outputs["Vector"]
        n = self.new("ShaderNodeTexNoise")
        self.put(n.inputs["Vector"], where); n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail; n.inputs["Roughness"].default_value = rough
        return n.outputs[0]


def material(name, color, rough=0.8, metal=0.0, vary=0.25, grain=None, grain_k=0.35, bump=0.25, wear=0.0, wear_color=(0.4, 0.36, 0.3),
             wear_metal=0.0, wear_rough=0.45, grime=0.5, grime_color=(0.05, 0.036, 0.024), dust=0.0, edge=0.002, pits=0.0, picture=None,
             picture_rough=None, scale=18.0, streaks=0.0, thread=0.0):
    """Paint, wood, metal or cloth with what the years did to it.

    grain: axis the wood runs along. wear: how much shows through at the edges. grime: what sits in the
    corners. dust: what lies on top. picture: (image, projection dict) laid over the colour: see lay()."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree; t.nodes.clear()
    n = Nodes(t)
    where = n.new("ShaderNodeTexCoord").outputs["Object"]
    big = n.noise(where, scale * 0.35, 3.0)
    fine = n.noise(where, scale * 3.0, 6.0, 0.6)
    tone = n.math("ADD", n.math("MULTIPLY", big, 0.65), n.math("MULTIPLY", fine, 0.35))
    c = n.mix(tuple(x * (1.0 - vary) for x in color), tuple(min(x * (1.0 + vary), 1.0) for x in color), n.step(tone, 0.30, 0.70))
    height = n.math("MULTIPLY", fine, 0.35)
    rgh = n.math("ADD", rough - 0.08, n.math("MULTIPLY", big, 0.16))
    if grain:
        stretch = {"X": (0.06, 1, 1), "Y": (1, 0.06, 1), "Z": (1, 1, 0.06)}[grain]
        lines = n.noise(where, scale * 9.0, 5.0, 0.62, stretch)
        bands = n.noise(where, scale * 2.2, 2.0, 0.5, stretch)
        dark = n.math("MULTIPLY", n.step(n.math("ADD", n.math("MULTIPLY", lines, 0.7), n.math("MULTIPLY", bands, 0.3)), 0.62, 0.36), grain_k * 1.6, clamp=True)
        c = n.mix(c, tuple(x * 0.34 for x in color), dark)
        height = n.math("SUBTRACT", height, n.math("MULTIPLY", dark, 1.1))
    if thread > 0.0:
        # Two sets of threads crossing, `thread` metres apart.
        sep = n.new("ShaderNodeSeparateXYZ"); n.put(sep.inputs[0], where)
        over = n.math("SINE", n.math("MULTIPLY", n.math("ADD", sep.outputs[0], sep.outputs[1]), TAU / thread))
        under = n.math("SINE", n.math("MULTIPLY", sep.outputs[2], TAU / thread))
        height = n.math("ADD", height, n.math("MULTIPLY", n.math("MULTIPLY", over, under), 0.30))
    if picture is not None:
        c, height, rgh = picture(n, where, c, height, rgh)
    geo = n.new("ShaderNodeNewGeometry")
    bev = n.new("ShaderNodeBevel", samples=6); bev.inputs["Radius"].default_value = edge
    metalness = metal
    if wear > 0.0:
        dot = n.new("ShaderNodeVectorMath", operation="DOT_PRODUCT")
        n.put(dot.inputs[0], bev.outputs[0]); n.put(dot.inputs[1], geo.outputs["Normal"])
        ridge = n.step(dot.outputs["Value"], 0.995, 0.86)
        open_air = n.new("ShaderNodeAmbientOcclusion", samples=6); open_air.inputs["Distance"].default_value = 0.012
        convex = n.step(open_air.outputs["AO"], 0.80, 0.97)
        flake = n.step(n.noise(where, scale * 1.3, 8.0, 0.68), 0.70 - 0.20 * wear, 0.735 - 0.20 * wear)
        rubbed = n.math("MULTIPLY", n.math("MULTIPLY", ridge, convex), n.step(n.noise(where, scale * 2.4, 6.0, 0.65), 0.62 - 0.34 * wear, 0.70 - 0.30 * wear))
        gone = n.math("MAXIMUM", rubbed, flake)
        c = n.mix(c, n.mix(wear_color, tuple(x * 0.45 for x in wear_color), n.step(fine, 0.4, 0.65)), gone)
        rgh = n.math("ADD", n.math("MULTIPLY", rgh, n.math("SUBTRACT", 1.0, gone)), n.math("MULTIPLY", gone, wear_rough))
        height = n.math("SUBTRACT", height, n.math("MULTIPLY", gone, 0.8))
        if wear_metal != metal:
            metalness = n.math("ADD", metal, n.math("MULTIPLY", gone, wear_metal - metal))
    if pits > 0.0:
        hole = n.math("MULTIPLY", n.step(n.noise(where, scale * 5.0, 4.0, 0.7), 0.62, 0.72), pits)
        c = n.mix(c, tuple(x * 0.4 for x in color), hole); height = n.math("SUBTRACT", height, hole); rgh = n.math("ADD", rgh, n.math("MULTIPLY", hole, 0.25))
    if grime > 0.0:
        ao = n.new("ShaderNodeAmbientOcclusion", samples=8); ao.inputs["Distance"].default_value = 0.030
        deep = n.math("MULTIPLY", n.step(n.math("ADD", ao.outputs["AO"], n.math("MULTIPLY", n.math("SUBTRACT", big, 0.5), 0.5)), 0.86, 0.30), grime)
        c = n.mix(c, grime_color, deep)
        rgh = n.math("ADD", rgh, n.math("MULTIPLY", deep, 0.2))
    if dust > 0.0:
        up = n.new("ShaderNodeSeparateXYZ"); n.put(up.inputs[0], geo.outputs["Normal"])
        lies = n.math("MULTIPLY", n.math("MULTIPLY", n.step(up.outputs[2], 0.25, 0.95), n.step(big, 0.25, 0.65)), dust)
        c = n.mix(c, DUST, lies); rgh = n.math("ADD", rgh, n.math("MULTIPLY", lies, 0.4))
    rel = n.new("ShaderNodeBump"); rel.inputs["Strength"].default_value = bump; rel.inputs["Distance"].default_value = 0.0012
    n.put(rel.inputs["Height"], height); n.put(rel.inputs["Normal"], bev.outputs[0])
    bsdf = n.new("ShaderNodeBsdfPrincipled")
    n.put(bsdf.inputs["Base Color"], c); n.put(bsdf.inputs["Roughness"], n.math("MINIMUM", n.math("MAXIMUM", rgh, 0.08), 1.0)); n.put(bsdf.inputs["Metallic"], metalness)
    n.put(bsdf.inputs["Normal"], rel.outputs[0])
    out = n.new("ShaderNodeOutputMaterial"); t.links.new(bsdf.outputs[0], out.inputs[0])
    glow = n.new("ShaderNodeEmission", name="Pass")
    m["made"] = True
    return m


def lay(image, axes, origin, size, facing=None, color=None, strength=1.0, repeat=False, relief=0.0, sink=0.0, mask_noise=0.0, multiply=False, rough=None):
    """Lays a picture on in object space. axes: which of x, y, z run across and up the picture; origin and
    size in metres; facing: only on surfaces looking this way; color: use the picture as a stencil."""

    def put(n, where, c, height, rgh):
        if axes in ("cloth", "htolc"):  # along the cloth itself, or turned a quarter
            where_on = n.new("ShaderNodeUVMap", uv_map="Cloth").outputs[0]; first, second = ("x", "y") if axes == "cloth" else ("y", "x")
        else:
            where_on = where; first, second = axes
        sep = n.new("ShaderNodeSeparateXYZ"); n.put(sep.inputs[0], where_on)
        u = n.math("DIVIDE", n.math("SUBTRACT", sep.outputs["xyz".index(first)], origin[0]), size[0])
        v = n.math("DIVIDE", n.math("SUBTRACT", sep.outputs["xyz".index(second)], origin[1]), size[1])
        both = n.new("ShaderNodeCombineXYZ"); n.put(both.inputs[0], u); n.put(both.inputs[1], v)
        tex = n.new("ShaderNodeTexImage", image=image, extension="REPEAT" if repeat else "CLIP", interpolation="Cubic")
        n.put(tex.inputs[0], both.outputs[0])
        k = tex.outputs["Alpha"] if color is None else tex.outputs["Color"]
        if color is not None:
            bw = n.new("ShaderNodeRGBToBW"); n.put(bw.inputs[0], tex.outputs["Color"]); k = bw.outputs[0]
        k = n.math("MULTIPLY", k, strength)
        if facing is not None:
            geo = n.new("ShaderNodeNewGeometry"); dot = n.new("ShaderNodeVectorMath", operation="DOT_PRODUCT")
            n.put(dot.inputs[0], geo.outputs["Normal"]); dot.inputs[1].default_value = facing
            k = n.math("MULTIPLY", k, n.step(dot.outputs["Value"], 0.3, 0.6))
        if mask_noise > 0.0:
            k = n.math("MULTIPLY", k, n.step(n.noise(where, 90.0, 7.0, 0.7), 0.26 + 0.22 * mask_noise, 0.36 + 0.22 * mask_noise))
        paint = color if color is not None else tex.outputs["Color"]
        c = n.mix(c, paint, k, "MULTIPLY" if multiply else "MIX")
        if relief:
            height = n.math("ADD", height, n.math("MULTIPLY", k, relief))
        if rough is not None:
            rgh = n.math("ADD", n.math("MULTIPLY", rgh, n.math("SUBTRACT", 1.0, k)), n.math("MULTIPLY", k, rough))
        return c, height, rgh

    return put


def stack(*layers):
    def put(n, where, c, height, rgh):
        for layer in layers:
            c, height, rgh = layer(n, where, c, height, rgh)
        return c, height, rgh
    return put


# ------------------------------------------------------------------ texture atlas

def pack(objects, weights, margin):
    """All islands of all objects in one square. A weight above 1 gives a small thing more texels."""
    for ob in objects:
        layer = ob.data.uv_layers[0].data; ob.data.uv_layers.active_index = 0
        a = np.empty(len(layer) * 2, dtype=np.float32); layer.foreach_get("uv", a)
        a *= weights.get(ob.name, 1.0); layer.foreach_set("uv", a)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=margin, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    used = 0.0; ground = 0.0
    for ob in objects:
        me = ob.data; me.calc_loop_triangles()
        uv = np.empty(len(me.loops) * 2, dtype=np.float32); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
        for tri in me.loop_triangles:
            a, b, c = (uv[i] for i in tri.loops)
            used += abs((b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])) * 0.5
            ground += tri.area
    return used, ground


def bake(objects, size, samples=8, shade_samples=48):
    """Colour and normal of every object into shared pictures, and shade, roughness and metal at half
    that size. Blender would pad each object's islands across its neighbours', so it is told to pad
    nothing: spread() does it afterwards, for all of them together."""
    s = bpy.context.scene
    s.render.bake.margin = 0
    s.render.bake.use_clear = False
    if s.world is None:
        s.world = bpy.data.worlds.new("World")
    passes = {"color": size, "normal": size, "ao": size // 2, "skin": size // 2, "where": size, "where_half": size // 2}
    pics = {}
    for which, wide in passes.items():
        img = bpy.data.images.new("bake_" + which, wide, wide, alpha=False, float_buffer=which != "color")
        img.colorspace_settings.name = "sRGB" if which == "color" else "Non-Color"
        img.generated_color = (0, 0, 0, 1)
        pics[which] = img
    mats = {m for ob in objects for m in ob.data.materials}
    for which, img in pics.items():
        for m in mats:
            _aim(m, which, img)
        s.cycles.samples = {"ao": shade_samples, "where": 1, "where_half": 1, "skin": samples}.get(which, samples)
        kind = {"normal": "NORMAL", "ao": "AO"}.get(which, "EMIT")
        for ob in objects:
            for other in bpy.data.objects:
                other.hide_render = other is not ob
            bpy.ops.object.select_all(action="DESELECT")
            ob.select_set(True); bpy.context.view_layer.objects.active = ob
            bpy.ops.object.bake(type=kind)
        print("  baked", which, flush=True)
    got = {}
    for which, img in pics.items():
        a = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32); img.pixels.foreach_get(a)
        got[which] = np.clip(a.reshape(img.size[1], img.size[0], 4)[::-1, :, :3], 0, 1)
    full, half = got["where"][..., 0] > 0.5, got["where_half"][..., 0] > 0.5
    return {"color": spread(got["color"], full, (0.44, 0.40, 0.35)), "normal": spread(got["normal"], full, (0.5, 0.5, 1.0)),
            "ao": spread(got["ao"], half, (1, 1, 1)), "rough": spread(got["skin"][..., :1], half, (0.8,)), "metal": spread(got["skin"][..., 1:2], half, (0.0,))}


def _aim(m, which, img):
    """Points a material at the picture, and shows the wanted part of it as light."""
    t = m.node_tree
    holder = t.nodes.get("Target") or t.nodes.new("ShaderNodeTexImage")
    holder.name = "Target"; holder.image = img; t.nodes.active = holder
    bsdf = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED"); out = next(x for x in t.nodes if x.type == "OUTPUT_MATERIAL"); glow = t.nodes["Pass"]
    if which in ("normal", "ao"):
        t.links.new(bsdf.outputs[0], out.inputs[0])
        return
    for l in list(glow.inputs[0].links):
        t.links.remove(l)
    if which.startswith("where"):
        glow.inputs[0].default_value = (1, 1, 1, 1)
    elif which == "color":
        t.links.new(bsdf.inputs["Base Color"].links[0].from_socket, glow.inputs[0])
    else:
        both = t.nodes.get("Skin") or t.nodes.new("ShaderNodeCombineXYZ")
        both.name = "Skin"
        for i, name in enumerate(("Roughness", "Metallic")):
            src = bsdf.inputs[name]
            if src.links:
                t.links.new(src.links[0].from_socket, both.inputs[i])
            else:
                both.inputs[i].default_value = src.default_value
        t.links.new(both.outputs[0], glow.inputs[0])
    t.links.new(glow.outputs[0], out.inputs[0])


def spread(a, there, ground, reach=24):
    """Every island keeps its own pixels; the gaps between them take the colour of whichever is nearest."""
    far, (y, x) = distance_transform_edt(~there, return_indices=True)
    out = a[y, x].copy()
    out[far > reach] = ground
    return out


# ------------------------------------------------------------------ levels of detail

def simpler(ob, share, name, smooth=50.0):
    """The same prop with `share` of its triangles, on the same texture."""
    me = ob.data.copy(); copy = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(copy)
    mod = copy.modifiers.new("Fewer", "DECIMATE"); mod.ratio = share; mod.use_collapse_triangulate = True
    deps = bpy.context.evaluated_depsgraph_get()
    done = bpy.data.meshes.new_from_object(copy.evaluated_get(deps), preserve_all_data_layers=True, depsgraph=deps)
    copy.modifiers.clear(); copy.data = done; done.name = name
    done.validate(verbose=False)
    soften(copy, smooth)
    return copy


def export(objects, path, atlas):
    """One .glb with every level of detail, all on one material that has only a name: the import script
    puts the shared atlas on it."""
    plain = bpy.data.materials.get("props_" + atlas) or bpy.data.materials.new("props_" + atlas)
    for ob in objects:
        if "Cloth" in ob.data.uv_layers:
            ob.data.uv_layers.remove(ob.data.uv_layers["Cloth"])
        ob.data.materials.clear(); ob.data.materials.append(plain)
        ob.data.polygons.foreach_set("material_index", [0] * len(ob.data.polygons))
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.hide_render = False; ob.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=False, export_materials="EXPORT",
                              export_tangents=False, export_normals=True, export_texcoords=True, export_vertex_color="NONE", export_animations=False,
                              export_skins=False, export_morph=False, export_extras=False)
