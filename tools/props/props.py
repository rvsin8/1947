"""The props themselves. Each function returns one Blender object at real size. Things that stand have
their origin on the ground under their middle; things that hang have it where they touch the wall."""
import math
import os

import bpy
import numpy as np

import kit
from kit import TAU, Shape, at, lay, material, stack

HERE = os.path.dirname(os.path.abspath(__file__))

UNDYED = (0.52, 0.45, 0.33)
INDIGO = (0.022, 0.040, 0.145)
MADDER = (0.255, 0.036, 0.022)
TURMERIC = (0.62, 0.335, 0.030)
LIME = (0.68, 0.55, 0.39)
CLAY = (0.32, 0.135, 0.066)
TEAK = (0.165, 0.085, 0.040)
IRON = (0.045, 0.075, 0.062)
BRONZE = (0.55, 0.34, 0.13)
OXBLOOD = (0.165, 0.040, 0.026)
CREAM = (0.80, 0.74, 0.60)
RAW_WOOD = (0.30, 0.185, 0.095)
BARE_METAL = (0.30, 0.285, 0.26)


def picture(name, colour=True):
    key = name + ("" if colour else "_mask")
    if key not in bpy.data.images:
        img = bpy.data.images.load(os.path.join(HERE, "patterns", name + ".webp"))
        img.name = key; img.colorspace_settings.name = "sRGB" if colour else "Non-Color"
    return bpy.data.images[key]


def computed(name, a):
    """A mask worked out here, as a picture for lay()."""
    h, w = a.shape
    img = bpy.data.images.new(name, w, h, float_buffer=True); img.colorspace_settings.name = "Non-Color"
    full = np.ones((h, w, 4), dtype=np.float32); full[..., :3] = a[::-1, :, None]
    img.pixels.foreach_set(full.ravel())
    return img


# ------------------------------------------------------------------ what they are made of

def home_materials():
    material("brass", (0.47, 0.30, 0.120), 0.38, 0.62, 0.28, bump=0.18, pits=0.35, grime=0.85, grime_color=(0.045, 0.028, 0.012), dust=0.18, scale=26, wear=0.35, wear_color=(0.68, 0.48, 0.21), wear_metal=0.75, wear_rough=0.28)
    material("lacquer_red", (0.215, 0.040, 0.024), 0.42, 0.0, 0.22, grain="Z", bump=0.3, wear=0.85, wear_color=RAW_WOOD, wear_rough=0.75, grime=0.8, dust=0.2)
    material("lacquer_dark", (0.050, 0.034, 0.026), 0.40, 0.0, 0.25, grain="Z", bump=0.3, wear=0.7, wear_color=RAW_WOOD, wear_rough=0.75, grime=0.7, dust=0.2)
    material("lacquer_gold", (0.42, 0.24, 0.045), 0.45, 0.0, 0.22, grain="Z", bump=0.3, wear=0.7, wear_color=RAW_WOOD, wear_rough=0.75, grime=0.7, dust=0.15)
    for axis in "XYZ":
        material("wood_" + axis.lower(), (0.215, 0.120, 0.058), 0.78, 0.0, 0.25, grain=axis, grain_k=0.55, bump=0.55, wear=0.35, wear_color=(0.33, 0.215, 0.12), wear_rough=0.8, grime=0.8, dust=0.3)
    material("webbing", UNDYED, 0.95, 0.0, 0.14, bump=0.6, thread=0.0042, grime=0.75, dust=0.25, scale=30)
    material("webbing_blue", (0.040, 0.062, 0.165), 0.95, 0.0, 0.20, bump=0.6, thread=0.0042, grime=0.6, dust=0.35, scale=30)
    material("cord", (0.46, 0.39, 0.275), 0.95, 0.0, 0.22, bump=0.7, thread=0.0034, grime=0.8, dust=0.1, scale=40)
    material("wash", LIME, 0.93, 0.0, 0.09, bump=0.35, wear=0.62, wear_color=(0.20, 0.115, 0.058), wear_rough=0.8, grime=0.35, scale=11,
             picture=stack(lay(picture("washed_board", False), "xz", (-0.13, 0.01), (0.26, 0.335), (0, -1, 0), color=(0.10, 0.085, 0.085), strength=0.85),
                           lay(picture("washed_board", False), "xz", (0.13, 0.345), (-0.26, -0.335), (0, -1, 0), color=(0.24, 0.19, 0.16), strength=0.55)))
    material("reed", (0.50, 0.36, 0.17), 0.62, 0.0, 0.22, bump=0.35, grain="X", grain_k=0.4, scale=50)
    material("inked", (0.012, 0.012, 0.017), 0.35, 0.0, 0.3, bump=0.2, grime=0.0)
    material("ink_wet", (0.006, 0.006, 0.010), 0.10, 0.0, 0.1, bump=0.05, grime=0.0)
    material("pot_clay", CLAY, 0.80, 0.0, 0.22, bump=0.45, grime=0.7, scale=45, wear=0.25, wear_color=(0.42, 0.20, 0.10),
             picture=lay(computed("ink_run", _ink_run()), "xz", (-0.032, 0.0), (0.064, 0.046), (0, -1, 0), color=(0.012, 0.012, 0.017), strength=0.92, rough=0.4))
    material("sprig", INDIGO, 0.95, 0.0, 0.06, bump=0.45, thread=0.0016, grime=0.55, dust=0.12, scale=14, picture=lay(picture("sprig"), "cloth", (0.0, 0.0), (0.30, 0.30), repeat=True))
    material("lining", UNDYED, 0.95, 0.0, 0.12, bump=0.45, thread=0.0016, grime=0.8, scale=14)
    material("strap", UNDYED, 0.95, 0.0, 0.10, bump=0.6, thread=0.0022, grime=0.7, dust=0.15, picture=lay(picture("check"), "cloth", (0.0, 0.0), (0.11, 0.11), repeat=True))
    material("fan_face", MADDER, 0.80, 0.0, 0.04, bump=0.55, thread=0.0014, grime=0.4, scale=14, picture=lay(picture("embroidery"), "xz", (0.012, -0.300), (0.236, 0.236), relief=0.7, rough=0.55))
    material("frill", (0.225, 0.034, 0.022), 0.95, 0.0, 0.16, bump=0.45, thread=0.0016, grime=0.7, dust=0.12)
    material("dhurrie", UNDYED, 0.96, 0.0, 0.06, bump=0.85, thread=0.0046, grime=0.7, dust=0.25, scale=12, picture=lay(picture("dhurrie"), "htolc", (0.0, 0.03), (0.40, 0.40), repeat=True, strength=0.80))
    material("hollow", (0.030, 0.022, 0.016), 0.95, bump=0.0, grime=0.0)


def _ink_run():
    y, x = np.mgrid[0:96, 0:128]
    x = x / 128; y = y / 96
    a = np.zeros((96, 128))
    for mid, low, wide in ((0.60, 0.80, 0.035), (0.52, 0.45, 0.022), (0.68, 0.36, 0.016)):
        a = np.maximum(a, np.clip(1.6 - np.abs(x - mid - 0.012 * np.sin(y * 11)) / wide * (1.0 + 0.5 * y), 0, 1) * (y < low))
    return np.maximum(a, np.clip((0.13 + 0.05 * np.sin(x * 19) - y) * 14, 0, 1))


def station_materials():
    material("teak", TEAK, 0.66, 0.0, 0.25, grain="X", grain_k=0.5, bump=0.5, wear=0.45, wear_color=(0.30, 0.185, 0.10), wear_rough=0.8, grime=0.8, dust=0.35,
             picture=stack(lay(computed("soot", _soot()), "xz", (-0.60, -0.20), (1.20, 0.44), (0, -1, 0), color=(0.013, 0.011, 0.010), strength=0.90, rough=0.95),
                           lay(computed("clean", _clean()), "xz", (0.26, -0.185), (0.24, 0.37), (0, -1, 0), color=(0.285, 0.170, 0.088), strength=0.95, rough=0.6)))
    material("teak_z", TEAK, 0.66, 0.0, 0.25, grain="Z", grain_k=0.5, bump=0.5, wear=0.45, wear_color=(0.30, 0.185, 0.10), wear_rough=0.8, grime=0.8, dust=0.3)
    material("handle", (0.150, 0.070, 0.034), 0.40, 0.0, 0.25, grain="Z", grain_k=0.4, bump=0.25, wear=0.5, wear_color=(0.33, 0.19, 0.09), wear_rough=0.45, grime=0.6)
    material("sign", IRON, 0.42, 0.0, 0.18, bump=0.2, wear=0.45, wear_color=(0.17, 0.062, 0.030), wear_rough=0.9, grime=0.6, dust=0.25,
             picture=lay(picture("lamp_room", False), "xz", (-0.40, 0.200), (0.80, 0.133), (0, -1, 0), color=CREAM, strength=0.96, mask_noise=0.35))
    material("iron", (0.052, 0.049, 0.046), 0.58, 0.55, 0.3, bump=0.45, wear=0.55, wear_color=(0.19, 0.070, 0.032), wear_metal=0.1, wear_rough=0.95, grime=0.5, dust=0.2)
    material("green_iron", IRON, 0.45, 0.0, 0.2, bump=0.3, wear=0.75, wear_color=(0.185, 0.068, 0.032), wear_rough=0.95, grime=0.7, dust=0.35, scale=13)
    material("lamp_paint", (0.205, 0.034, 0.022), 0.42, 0.0, 0.2, bump=0.25, wear=0.72, wear_color=(0.105, 0.098, 0.090), wear_metal=0.65, wear_rough=0.5, grime=0.85, dust=0.2, scale=24)
    material("lamp_black", (0.026, 0.024, 0.022), 0.60, 0.1, 0.3, bump=0.35, wear=0.55, wear_color=(0.17, 0.155, 0.14), wear_metal=0.7, wear_rough=0.45, grime=0.4, dust=0.3, scale=24)
    material("lamp_brass", (0.42, 0.265, 0.10), 0.36, 0.62, 0.25, bump=0.2, pits=0.3, grime=0.9, grime_color=(0.03, 0.02, 0.01), scale=40)
    material("red_glass", (0.270, 0.012, 0.007), 0.10, 0.0, 0.25, bump=0.03, grime=0.35, dust=0.0, scale=30)
    material("tin", BARE_METAL, 0.45, 0.75, 0.2, bump=0.25, pits=0.4, wear=0.3, wear_color=(0.20, 0.080, 0.038), wear_metal=0.1, wear_rough=0.9, grime=0.7, dust=0.15, scale=30)
    material("rag", (0.32, 0.27, 0.20), 0.96, 0.0, 0.3, bump=0.5, thread=0.003, grime=0.9, scale=20)
    material("bell", (0.37, 0.205, 0.075), 0.40, 0.62, 0.30, bump=0.2, pits=0.4, wear=0.45, wear_color=(0.62, 0.41, 0.16), wear_metal=0.75, wear_rough=0.27, grime=0.9, grime_color=(0.030, 0.028, 0.016), scale=22)
    material("bucket_red", (0.225, 0.034, 0.022), 0.46, 0.0, 0.16, bump=0.3, wear=0.62, wear_color=(0.22, 0.20, 0.175), wear_metal=0.6, wear_rough=0.55, grime=0.7, dust=0.15, scale=15,
             picture=lay(picture("fire", False), "xz", (-0.100, 0.500), (0.20, 0.10), (0, -1, 0), color=CREAM, strength=0.95, mask_noise=0.45))
    material("bucket_red_left", (0.225, 0.034, 0.022), 0.46, 0.0, 0.16, bump=0.3, wear=0.62, wear_color=(0.22, 0.20, 0.175), wear_metal=0.6, wear_rough=0.55, grime=0.7, dust=0.15, scale=15,
             picture=lay(picture("fire", False), "xz", (-0.440, 0.500), (0.20, 0.10), (0, -1, 0), color=CREAM, strength=0.95, mask_noise=0.45))
    material("bucket_red_low", (0.225, 0.034, 0.022), 0.46, 0.0, 0.16, bump=0.3, wear=0.62, wear_color=(0.22, 0.20, 0.175), wear_metal=0.6, wear_rough=0.55, grime=0.7, dust=0.15, scale=15,
             picture=lay(picture("fire", False), "xz", (-0.100, 0.080), (0.20, 0.10), (0, -1, 0), color=CREAM, strength=0.95, mask_noise=0.45))
    material("zinc", (0.27, 0.265, 0.25), 0.52, 0.6, 0.2, bump=0.25, pits=0.4, wear=0.35, wear_color=(0.20, 0.085, 0.040), wear_metal=0.1, wear_rough=0.95, grime=0.7, scale=25)
    material("sand", (0.40, 0.285, 0.165), 0.98, 0.0, 0.18, bump=1.0, grime=0.15, scale=60)
    material("water", (0.012, 0.016, 0.015), 0.05, 0.0, 0.1, bump=0.0, grime=0.0)
    crate = dict(rough=0.86, vary=0.24, grain_k=0.6, bump=0.7, wear=0.30, wear_color=(0.42, 0.29, 0.17), wear_rough=0.9, grime=0.8, dust=0.40, scale=15)
    material("deal_x", (0.270, 0.170, 0.088), grain="X", picture=lay(picture("crate_end", False), "xz", (-0.27, 0.0), (0.54, 0.42), (0, -1, 0), color=(0.020, 0.018, 0.018), strength=0.86, mask_noise=0.35), **crate)
    material("deal_y", (0.262, 0.162, 0.082), grain="Y", **crate)
    material("deal_z", (0.250, 0.152, 0.076), grain="Z", **crate)
    material("hemp", (0.36, 0.265, 0.150), 0.96, 0.0, 0.25, bump=0.9, thread=0.0062, grime=0.8, dust=0.15, scale=30)
    material("straw", (0.58, 0.42, 0.17), 0.8, 0.0, 0.25, bump=0.3, grime=0.4)
    material("dark", (0.018, 0.013, 0.010), 0.95, bump=0.0, grime=0.0)


def _lamp_outline(x, z):
    """Whether a point, from the hook down, lies behind a hanging lamp."""
    body = (np.abs(x) < 0.070) & (z < -0.150) & (z > -0.325)
    foot = (np.abs(x) < 0.078) & (z < -0.322) & (z > -0.342)
    roof = (np.abs(x) < 0.070 - (z + 0.150) * 0.9) & (z >= -0.150) & (z < -0.112)
    pipe = (np.abs(x) < 0.036) & (z >= -0.112) & (z < -0.050)
    return body | foot | roof | pipe


def _soot():
    """Years of lamp smoke on the board, thickest over the hooks."""
    h, w = 220, 600
    z, x = np.mgrid[0:h, 0:w]
    x = x / w * 1.20 - 0.60; z = 0.24 - z / h * 0.44
    a = np.zeros((h, w)); r = np.random.default_rng(9)
    for hook in (-0.38, 0.0, 0.38):
        rise = np.clip((z + 0.20) / 0.40, 0, 1)
        a += np.exp(-((x - hook) / (0.055 + 0.075 * rise)) ** 2) * (0.25 + 0.75 * rise)
    from PIL import Image
    cloud = np.asarray(Image.fromarray((r.random((11, 30)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), dtype=float) / 255
    return np.clip(a * (0.55 + 0.6 * cloud), 0, 1) ** 0.85


def _clean():
    """Where the third lamp has always hung, the wood behind it has stayed clean."""
    from PIL import Image, ImageFilter
    h, w = 370, 240
    z, x = np.mgrid[0:h, 0:w]
    x = x / w * 0.24 - 0.12; z = 0.185 - z / h * 0.37
    a = _lamp_outline(x, z - 0.172).astype(float)
    return np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3.0)), dtype=float) / 255


def arc(cx, cz, r, a0, a1, n, y=0.0, rz=None):
    rz = r if rz is None else rz
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / (n - 1))) * r, y, cz + math.sin(math.radians(a0 + (a1 - a0) * i / (n - 1))) * rz) for i in range(n)]


def peg(s, y=-0.085, mat="wood_y"):
    """A whittled peg out of the wall."""
    s.tube([(0, 0.02, -0.004), (0, y * 0.5, 0.0), (0, y * 0.92, 0.004), (0, y, 0.006)], [0.0125, 0.0115, 0.0105, 0.007], mat, 10)


# ------------------------------------------------------------------ the house

def writing_board():
    """A child's washed writing board with its handle on top."""
    s = Shape(3)
    w, h = 0.135, 0.345
    def corner(cx, cz, r, a0):
        return [(cx + math.cos(math.radians(a0 + t)) * r, cz + math.sin(math.radians(a0 + t)) * r) for t in (0, 45, 90)]
    hw, neck = 0.030, h + 0.082
    o = corner(-w + 0.006, 0.006, 0.006, 180) + corner(w - 0.006, 0.006, 0.006, 270) + corner(w - 0.010, h - 0.010, 0.010, 0)
    o += [(hw + 0.010, h), (hw + 0.002, h + 0.008), (hw, h + 0.020)] + corner(hw - 0.012, neck - 0.012, 0.012, 0) + corner(-hw + 0.012, neck - 0.012, 0.012, 90)
    o += [(-hw, h + 0.020), (-hw - 0.002, h + 0.008), (-hw - 0.010, h)] + corner(-w + 0.010, h - 0.010, 0.010, 90)
    s.slab(o, 0.0135, "wash", 0.0022)
    return s.build("writing_board")


def ink_and_pen():
    """A squat clay inkwell with a wad of cotton in it, and a reed pen cut on the slant."""
    s = Shape(4)
    s.lathe([(0, 0), (0.021, 0), (0.024, 0.003), (0.0305, 0.013), (0.0312, 0.021), (0.0270, 0.032), (0.0185, 0.0385), (0.0170, 0.0415), (0.0192, 0.0455), (0.0178, 0.0468), (0.0138, 0.0450), (0.0128, 0.0400), (0.0150, 0.0340)], "pot_clay", 26, dents=lambda t, z: 0.012 * math.sin(3 * t + z * 90))
    s.lathe([(0.0160, 0.0352), (0.0105, 0.0372), (0.0050, 0.0356), (0.0, 0.0366)], "ink_wet", 18, dents=lambda t, z: 0.10 * math.sin(5 * t))
    pen = [(0.052, -0.018, 0.0045), (0.085, -0.026, 0.0048), (0.120, -0.0345, 0.0048), (0.160, -0.044, 0.0046), (0.192, -0.052, 0.0044)]
    s.tube(pen, [0.0040, 0.0043, 0.0041, 0.0042, 0.0038], "reed", 10)
    for x, y in ((0.103, -0.0304), (0.171, -0.0467)):
        s.tube([(x - 0.0015, y + 0.0004, 0.0047), (x, y, 0.0047), (x + 0.0015, y - 0.0004, 0.0047)], [0.0043, 0.0049, 0.0043], "reed", 10)
    s.tube([(0.053, -0.0183, 0.0044), (0.042, -0.0156, 0.0030), (0.031, -0.0129, 0.0016)], [0.0039, 0.0026, 0.0009], "inked", 8, squash=0.7)
    return s.build("ink_and_pen")


def _hung_bag(cols=52, rows=26):
    """Lets a cotton bag with two books in it hang from its two strap ends until it comes to rest."""
    scene = bpy.context.scene
    wide, tall = 0.285, 0.33
    pts, ring = [], []
    for j in range(rows + 1):
        v = j / rows
        for i in range(cols):
            t = TAU * i / cols
            deep = 0.040 * min(1.0, (1 - v) * 4 + 0.10)
            pts.append((math.cos(t) * wide * 0.5, math.sin(t) * deep - 0.062, -v * tall))
    faces = [(j * cols + i, (j + 1) * cols + i, (j + 1) * cols + (i + 1) % cols, j * cols + (i + 1) % cols) for j in range(rows) for i in range(cols)]
    me = bpy.data.meshes.new("cloth"); me.from_pydata(pts, [], faces); me.update()
    ob = bpy.data.objects.new("cloth", me); scene.collection.objects.link(ob)
    held = ob.vertex_groups.new(name="held")
    grip = 0.118
    ob.shape_key_add(name="Basis"); drawn = ob.shape_key_add(name="drawn")
    for c in (0, cols // 2):
        for i in range(-2, 3):
            for j in range(2):
                k = j * cols + (c + i) % cols
                held.add([k], 1.0, "REPLACE")
                x, y, z = pts[k]; side = 1 if c == 0 else -1
                drawn.data[k].co = (side * grip + (x - side * wide * 0.5) * 0.5, y * 0.4 - 0.026, z)
    drawn.value = 0.0; drawn.keyframe_insert("value", frame=1); drawn.value = 1.0; drawn.keyframe_insert("value", frame=30)
    for size, place in (((0.228, 0.030, 0.180), (0.008, -0.052, -tall + 0.085)), ((0.200, 0.022, 0.150), (-0.008, -0.079, -tall + 0.070)), ((1.4, 0.02, 1.4), (0, 0.012, -0.2))):
        bpy.ops.mesh.primitive_cube_add(size=1, location=place); b = bpy.context.object
        b.scale = size; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        m = b.modifiers.new("c", "COLLISION"); b.collision.thickness_outer = 0.004; b.collision.cloth_friction = 12; b.name = "book"
    m = ob.modifiers.new("cloth", "CLOTH"); c = m.settings
    c.quality = 10; c.mass = 0.30; c.tension_stiffness = 40; c.compression_stiffness = 40; c.shear_stiffness = 12; c.bending_stiffness = 6.0; c.air_damping = 4
    c.vertex_group_mass = "held"; c.pin_stiffness = 1.0
    m.collision_settings.distance_min = 0.003; m.collision_settings.collision_quality = 4; m.collision_settings.use_self_collision = True; m.collision_settings.self_distance_min = 0.003
    m.point_cache.frame_start = 1; m.point_cache.frame_end = 130
    for f in range(1, 131):
        scene.frame_set(f)
    got = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    out = np.array([v.co[:] for v in got.vertices]).reshape(rows + 1, cols, 3)
    for o in list(bpy.data.objects):
        if o.name.startswith(("cloth", "book")):
            bpy.data.objects.remove(o, do_unlink=True)
    scene.frame_set(1)
    return out, wide, tall


def school_bag():
    """A cotton bag on a peg, with two books in it and room for the board."""
    s = Shape(6)
    p, wide, tall = _hung_bag()
    p[..., 2] -= 0.215  # hangs below the peg
    for i in range(3):  # wash out the grid of the simulation, keep its folds
        near = 0.25 * (np.roll(p, 1, 1) + np.roll(p, -1, 1) + np.concatenate([p[:1], p[:-1]]) + np.concatenate([p[1:], p[-1:]]))
        p[2:-1] = 0.45 * p[2:-1] + 0.55 * near[2:-1]
    p[-1] = 0.5 * (p[-1] + p[-1][(-np.arange(p.shape[1])) % p.shape[1]])  # the seam is closed
    ring = np.concatenate([p, p[:, :1]], 1)[::-1]  # from the bottom up
    around = np.linspace(0, wide * 2.05, ring.shape[1]); up = np.linspace(0, tall, ring.shape[0])
    cl = (np.repeat(around[None], ring.shape[0], 0), np.repeat(up[:, None], ring.shape[1], 1))
    s.grid(ring, "sprig", wrap=True, cloth=cl)
    # A turned-in hem and the lining as far as it can be seen.
    top = ring[-1]; mid = top[:-1].mean(0)
    def drawn(k, down, in_by=0.0):
        d = top - mid; d[:, 2] = 0
        return top - d * in_by - d / np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None] * k - np.array([0, 0, down])
    s.grid(np.stack([top, drawn(0.0015, -0.0015), drawn(0.003, 0.0), drawn(0.004, 0.022, 0.12), drawn(0.004, 0.050, 0.34)]), "lining", wrap=True)
    s.grid(np.stack([drawn(0.004, 0.049, 0.33), np.repeat((mid - np.array([0, 0, 0.052]))[None], len(top), 0)]), "hollow", wrap=True)
    n = p.shape[1]
    for c in (0, n // 2):
        foot = p[1, c]; side = 1 if foot[0] > 0 else -1
        path = [foot + np.array([0, -0.004, -0.025]), foot + np.array([0, -0.004, 0.0]), foot * [0.80, 1, 1] + [0, -0.006, 0.055], foot * [0.42, 1, 1] + [0, -0.012, 0.135], [side * 0.012, -0.046, -0.006], [0, -0.047, 0.0150]]
        path = np.array(path); t = np.linspace(0, 1, 15); q = np.stack([np.interp(t, np.linspace(0, 1, len(path)), path[:, k]) for k in range(3)], 1)
        w = np.array([0, 1.0, 0]) * 0.011
        rows = np.stack([q + w * (0.55 + 0.45 * np.cos(t * 3.0))[:, None] * side, q - w * (0.55 + 0.45 * np.cos(t * 3.0))[:, None] * side], 1)
        # The strap lies flat against the bag and turns edgeways over the peg.
        turn = np.clip(1 - t * 2.2, 0, 1)[:, None]
        flat = np.array([1.0, 0, 0]) * 0.011
        rows = np.stack([q + (w * (1 - turn) * side + flat * turn), q - (w * (1 - turn) * side + flat * turn)], 1)
        if side > 0:
            rows = rows[:, ::-1]
        s.sheet(rows if side > 0 else rows[:, ::-1], "strap", 0.0022)
    peg(s)
    return s.build("school_bag", 60)


def hand_fan():
    """A fan that turns on its stick: embroidered cotton, a frill on three sides, a lacquered handle."""
    s = Shape(7)
    peg(s, -0.05)
    y = -0.034
    stick = [(0.0, -0.455), (0.0075, -0.455), (0.0098, -0.449), (0.0104, -0.437), (0.0078, -0.428), (0.0092, -0.420), (0.0106, -0.400), (0.0114, -0.372), (0.0100, -0.345), (0.0076, -0.334), (0.0100, -0.327), (0.0100, -0.318), (0.0070, -0.310), (0.0066, -0.052), (0.0092, -0.046), (0.0092, -0.036), (0.0062, -0.030), (0.0074, -0.020), (0.0, -0.014)]
    # Bands of lacquer, as the lathe left them.
    for a, b, mat in ((0, 5, "lacquer_red"), (4, 9, "lacquer_dark"), (8, 13, "lacquer_gold"), (12, 14, "lacquer_red"), (13, 19, "lacquer_dark")):
        s.lathe(stick[a:b], mat, 14, at(0, y, 0))
    # The face, stretched but not quite flat.
    n = 13
    def face(front):
        rows = []
        for j in range(n):
            v = j / (n - 1); row = []
            for i in range(n):
                u = i / (n - 1)
                belly = 0.0065 * math.sin(math.pi * u) * math.sin(math.pi * v) + 0.0016 * math.sin(u * 9 + v * 4)
                x = 0.004 + u * 0.246; z = -0.304 + v * 0.244 - 0.010 * u * u
                row.append((x, y - 0.0052 - belly if front else y + 0.0052 - belly * 0.8, z))
            rows.append(row if front else row[::-1])
        return rows
    s.grid(face(True), "fan_face"); s.grid(face(False), "frill")
    # The frame, wound with the same cotton.
    s.tube([(0.004, y, -0.306), (0.13, y, -0.309), (0.250, y, -0.316), (0.2525, y, -0.19), (0.250, y, -0.070), (0.13, y, -0.063), (0.004, y, -0.060)], 0.0060, "frill", 7)
    s.lathe([(0.0098, -0.312), (0.0112, -0.300), (0.0108, -0.18), (0.0112, -0.066), (0.0098, -0.056)], "frill", 12, at(0, y, 0))
    # The frill, gathered: more cloth than frame.
    way = []
    for t in np.linspace(0, 1, 26):
        way.append(((0.010 + 0.240 * t, -0.306 - 0.010 * t), (0, -1)))
    for t in np.linspace(0, 1, 7)[1:-1]:
        way.append(((0.250, -0.316), (math.sin(t * math.pi / 2), -math.cos(t * math.pi / 2))))
    for t in np.linspace(0, 1, 26):
        way.append(((0.251, -0.314 + 0.242 * t), (1, 0)))
    for t in np.linspace(0, 1, 7)[1:-1]:
        way.append(((0.250, -0.072), (math.cos(t * math.pi / 2), math.sin(t * math.pi / 2))))
    for t in np.linspace(0, 1, 26):
        way.append(((0.250 - 0.240 * t, -0.072 + 0.010 * t), (0, 1)))
    rows = []
    for k, out in ((0, 0.0), (1, 0.016), (2, 0.032), (3, 0.046)):
        row = []
        for i, ((x, z), (nx, nz)) in enumerate(way):
            f = out / 0.046; wave = math.sin(i * 1.92 + 0.5 * math.sin(i * 0.7)) * 0.0088 * f ** 0.8; droop = 0.004 * f * f * math.sin(i * 0.9)
            row.append((x + nx * (out + droop), y + wave, z + nz * (out + droop) - 0.005 * f * abs(nx)))
        rows.append(row)
    s.sheet(np.array(rows)[::-1], "frill", 0.0012)
    # The loop it hangs by, and a tassel.
    s.tube([(0.004, y, -0.026), (0.013, y + 0.002, -0.012), (0.012, y + 0.004, 0.006), (0.0, y + 0.004, 0.0145), (-0.012, y + 0.004, 0.006), (-0.013, y + 0.002, -0.012), (-0.004, y, -0.026)], 0.0021, "cord", 6)
    for i in range(7):
        a = i * 0.9; s.tube([(-0.008, y - 0.004, -0.030), (-0.012 + 0.003 * math.cos(a), y - 0.009 + 0.002 * math.sin(a), -0.046), (-0.013 + 0.007 * math.cos(a), y - 0.009 + 0.005 * math.sin(a), -0.075 - 0.004 * (i % 3))], 0.0014, "cord", 4)
    return s.build("hand_fan", 50)


def low_stool():
    """A low woven stool on four turned legs, for whoever sits by the fire."""
    s = Shape(8)
    half = 0.185; top = 0.205
    leg = [(0, 0), (0.0145, 0), (0.0160, 0.004), (0.0135, 0.014), (0.0150, 0.022), (0.0225, 0.040), (0.0262, 0.062), (0.0235, 0.084), (0.0160, 0.102), (0.0148, 0.110), (0.0205, 0.116), (0.0205, 0.124), (0.0165, 0.129), (0.0200, 0.140), (0.0250, 0.160), (0.0258, 0.176), (0.0258, 0.222), (0.0225, 0.230), (0.0160, 0.234), (0.0185, 0.244), (0.0175, 0.256), (0.0110, 0.263), (0, 0.264)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            place = at(sx * half, sy * half, 0, rz=sx * 20 + sy * 50)
            for a, b, mat in ((0, 5, "lacquer_dark"), (4, 9, "lacquer_red"), (8, 13, "lacquer_gold"), (12, 17, "lacquer_red"), (16, 18, "lacquer_dark"), (17, 23, "lacquer_red")):
                s.lathe(leg[a:b], mat, 18, place)
    for k in (-1, 1):
        s.tube([(-half, k * half, top - 0.006), (0, k * half, top - 0.009), (half, k * half, top - 0.006)], 0.0125, "wood_x", 10)
        s.tube([(k * half, -half, top + 0.004), (k * half, 0, top + 0.001), (k * half, half, top + 0.004)], 0.0125, "wood_y", 10)
    n = 13; pitch = 0.0252; wide = 0.0232
    def sag(x, y):
        return top + 0.0125 - 0.017 * max(0.0, (1 - (x / half) ** 2)) * max(0.0, (1 - (y / half) ** 2))
    for way in (0, 1):
        for i in range(n):
            c = (i - (n - 1) / 2) * pitch + s.rng.normal(0, 0.0006)
            pts = [(-half - 0.0140, -0.0215), (-half - 0.0142, -0.004), (-half - 0.006, 0.0058)]
            for j in range(-1, 2 * n):
                q = (j / 2 - (n - 1) / 2) * pitch
                over = 1 if (i + (j // 2) + way) % 2 == 0 else -1
                pts.append((q, (0.0021 * over if j % 2 == 0 else 0.0), "in"))
            pts += [(half + 0.006, 0.0058), (half + 0.0142, -0.004), (half + 0.0140, -0.0215)]
            rows = []
            for p in pts:
                along, lift = p[0], p[1]
                row = []
                for e in (-0.5, 0.5):
                    a = c + e * wide
                    x, y = (along, a) if way == 0 else (a, along)
                    z = sag(x, y) + lift if len(p) == 3 else top + lift + (-0.006 if way else 0.004)
                    row.append((x, y, z))
                rows.append(row if way == 0 else row[::-1])
            rows = np.array(rows)[:, ::-1]
            s.grid(rows, "webbing_blue" if i in (2, 3, 9, 10) else "webbing")
    return s.build("low_stool")


def tiffin():
    """Three brass bowls and a lid, held by a clasp on either side."""
    s = Shape(9)
    def dent(t, z):
        return -0.045 * math.exp(-((t - 4.1) / 0.30) ** 2 - ((z - 0.088) / 0.018) ** 2) - 0.020 * math.exp(-((t - 5.4) / 0.25) ** 2 - ((z - 0.030) / 0.014) ** 2)
    r = 0.0640
    s.lathe([(0, 0.004), (r - 0.012, 0.004), (r - 0.009, 0.0), (r - 0.004, 0.0005), (r - 0.003, 0.006), (r - 0.002, 0.010)], "brass", 44)
    for i in range(3):
        z = 0.008 + i * 0.0520
        s.lathe([(r - 0.0050, z), (r - 0.0012, z + 0.005), (r, z + 0.012), (r, z + 0.0205), (r - 0.0009, z + 0.0213), (r, z + 0.0221), (r, z + 0.0250), (r - 0.0009, z + 0.0258), (r, z + 0.0266), (r, z + 0.0430), (r + 0.0022, z + 0.0452), (r + 0.0026, z + 0.0480), (r + 0.0012, z + 0.0500), (r - 0.0040, z + 0.0505), (r - 0.0052, z + 0.0525)], "brass", 44, dents=dent)
    z = 0.1645
    s.lathe([(r - 0.003, z - 0.002), (r + 0.0022, z), (r + 0.0028, z + 0.0035), (r + 0.0010, z + 0.0062), (r - 0.007, z + 0.0085), (r - 0.018, z + 0.0125), (r - 0.036, z + 0.0170), (0.012, z + 0.0190), (0.0085, z + 0.0200), (0.0065, z + 0.0235), (0.0095, z + 0.0275), (0.0088, z + 0.0315), (0.004, z + 0.0335), (0, z + 0.0338)], "brass", 44)
    for k in (-1, 1):
        x = k * (r + 0.0052)
        strap = [(x * 0.80, -0.0012), (x * 0.97, -0.0010), (x, 0.0040), (x, 0.060), (x, 0.120), (x, 0.168), (x * 0.985, 0.1762)]
        rows = np.array([[(px, -0.0078, pz), (px, 0.0078, pz)] for px, pz in strap])
        s.sheet(rows if k > 0 else rows[:, ::-1], "brass", 0.0020)
        s.lathe([(0.0052, 0), (0.0046, 0.0026), (0, 0.0034)], "brass", 12, at(x + k * 0.0002, 0, 0.156, ry=90 * k))
    bail = arc(0, 0.158, r + 0.0085, 0, 180, 23, rz=0.0720)
    s.tube(bail, 0.0030, "brass", 8)
    s.tube([(math.cos(math.radians(a)) * (r + 0.0085), 0, 0.158 + math.sin(math.radians(a)) * 0.0720) for a in np.linspace(66, 114, 9)], [0.0034, 0.0056, 0.0062, 0.0064, 0.0065, 0.0064, 0.0062, 0.0056, 0.0034], "lacquer_dark", 10)
    return s.build("tiffin")


def rolled_dhurrie():
    """A striped cotton rug, rolled up and tied twice."""
    s = Shape(10)
    long = 0.80; turns = 5.4; gap = 0.0122; core = 0.016
    def spot(a, off=0.0):
        r = core + gap * a / TAU + off
        x, z = math.cos(a) * r * 1.05, math.sin(a) * r * 0.97
        return x, z
    full = turns * TAU
    lift = core + gap * turns
    def floor(z):  # its own weight has flattened it underneath
        low = -lift * 0.97 + 0.006
        return max(z, low) if z > low - 0.004 else low
    xs = np.linspace(-long / 2, long / 2, 19)
    pinch = lambda x: 1.0 - 0.10 * (math.exp(-((x - 0.22) / 0.020) ** 2) + math.exp(-((x + 0.20) / 0.020) ** 2))
    a0 = full - TAU * 1.04
    ang = np.linspace(a0, full, 45)
    rows, cu, cv = [], [], []
    run = 0.0; last = None
    for a in ang:
        y, z = spot(a)
        if last is not None:
            run += math.dist(last, (y, z))
        last = (y, z)
        rows.append([(x, -y * pinch(x), floor(z * pinch(x) + 0.0012 * math.sin(x * 21 + a * 2)) + lift * 0.97 - 0.006) for x in xs])
        cu.append(list(xs - xs[0])); cv.append([run] * len(xs))
    s.grid(np.array(rows), "dhurrie", cloth=(np.array(cu), np.array(cv)))
    r = np.random.default_rng(5)
    for end in (-1, 1):
        a = np.linspace(TAU * 0.4, full, 118)
        slip = np.interp(a, np.linspace(0, full, 12), r.normal(0, 0.0045, 12))
        strip = []
        for ai, sl in zip(a, slip):
            x = end * (long / 2 + sl * (1 - ai / full))
            pair = []
            for off in (0.0, -0.0092):
                y, z = spot(ai, off); pair.append((x, -y, floor(z) + lift * 0.97 - 0.006))
            strip.append(pair if end < 0 else pair[::-1])
        s.grid(np.array(strip), "lining")
        ring = [(end * (long / 2 - 0.014), -math.cos(t) * lift * 0.93, floor(math.sin(t) * lift * 0.90) + lift * 0.97 - 0.006) for t in np.linspace(0, TAU, 25)[:-1]]
        s.poly(ring, "hollow", (end, 0, 0))
    # The loose edge, its warp ends knotted in small bunches.
    y1, z1 = spot(full)
    for i in range(34):
        x = -long / 2 + 0.012 + i * (long - 0.024) / 33 + r.normal(0, 0.0015)
        base = np.array([x, -y1, floor(z1) + lift * 0.97 - 0.006])
        lean = r.normal(0, 0.005)
        s.tube([base + [0, 0.002, -0.001], base + [lean * 0.3, -0.006, 0.0035], base + [lean * 0.7, -0.016, 0.0012], base + [lean, -0.026 + r.normal(0, 0.003), -0.0045]], [0.0022, 0.0030, 0.0022, 0.0012], "cord", 5)
    for x in (0.22, -0.20):
        ring = []
        for t in np.linspace(0, TAU, 33)[:-1]:
            y, z = math.cos(t) * (lift + 0.0005) * 1.05 * 0.925, math.sin(t) * (lift + 0.0005) * 0.97 * 0.925
            ring.append((x + 0.004 * math.sin(t * 2 + x * 9), -y, max(floor(z), -lift * 0.97 + 0.0085) + lift * 0.97 - 0.006))
        s.tube(ring, 0.0036, "cord", 7, closed=True)
        top = np.array([x, -0.034, lift * 1.855])
        s.lathe([(0, -0.007), (0.0075, -0.004), (0.0088, 0.001), (0.0060, 0.006), (0, 0.008)], "cord", 9, at(*top, rx=60))
        s.tube([top, top + [0.022, -0.016, 0.004], top + [0.046, -0.030, -0.016], top + [0.052, -0.038, -0.045]], [0.0034, 0.0033, 0.0032, 0.0040], "cord", 6)
        s.tube([top, top + [-0.020, -0.018, 0.002], top + [-0.032, -0.034, -0.022]], [0.0034, 0.0033, 0.0040], "cord", 6)
    return s.build("rolled_dhurrie", 55)


# ------------------------------------------------------------------ the station

def lamp_rack():
    """A board with three hooks for the red lamps. Two of them are in use."""
    s = Shape(20)
    for i, (z, h) in enumerate(((0.090, 0.1800), (-0.0895, 0.1800))):
        s.box((1.16, 0.024, h), "teak", at(0, -0.012, z, ry=0.15 * (1 - 2 * i)), 0.004, back=False)
    for x in (-0.50, 0.50):
        s.box((0.050, 0.016, 0.340), "teak_z", at(x, -0.030, 0), 0.003, back=False)
        for z in (-0.125, -0.045, 0.045, 0.125):
            s.lathe([(0.0065, 0), (0.0055, 0.0025), (0, 0.0035)], "iron", 9, at(x, -0.0375, z, rx=90))
    s.box((0.82, 0.014, 0.150), "sign", at(0, -0.012, 0.266), 0.005, back=False)
    for x in (-0.385, 0.385):
        s.lathe([(0.0085, 0), (0.0070, 0.003), (0, 0.004)], "iron", 10, at(x, -0.0185, 0.266, rx=90))
    s.box((1.20, 0.130, 0.022), "teak", at(0, -0.064, -0.190), 0.004)
    for x in (-0.42, 0.42):
        o = [(0.0, 0.0), (0.0, -0.115), (0.018, -0.112), (0.030, -0.080), (0.055, -0.050), (0.088, -0.034), (0.110, -0.022), (0.112, 0.0)]
        s.slab(o, 0.022, "teak_z", 0.003, place=at(x, 0, -0.201, rz=-90))
    for x in (-0.38, 0.0, 0.38):
        s.box((0.034, 0.005, 0.062), "iron", at(x, -0.0265, 0.150), 0.0015)
        s.tube([(x, -0.027, 0.158), (x, -0.055, 0.156), (x, -0.090, 0.158), (x, -0.112, 0.168), (x, -0.120, 0.184), (x, -0.114, 0.197)], [0.0062, 0.0060, 0.0060, 0.0058, 0.0052, 0.0044], "iron", 8, fine=2)
    # An oil can with a long spout stands under the empty hook, and a rag hangs over the ledge.
    can = at(0.335, -0.066, -0.179)
    s.lathe([(0, 0), (0.040, 0), (0.0425, 0.002), (0.0425, 0.006), (0.0405, 0.008), (0.0385, 0.050), (0.0360, 0.060), (0.0200, 0.082), (0.0125, 0.088), (0.0125, 0.100), (0.0145, 0.101), (0.0145, 0.108), (0.0, 0.110)], "tin", 24, can)
    s.tube([(0.335 + 0.026, -0.066, -0.179 + 0.052), (0.335 + 0.062, -0.068, -0.179 + 0.086), (0.335 + 0.092, -0.070, -0.179 + 0.132), (0.335 + 0.112, -0.071, -0.179 + 0.150)], [0.0085, 0.0058, 0.0040, 0.0030], "tin", 8, fine=3)
    s.tube([(0.335 - 0.013, -0.066, -0.179 + 0.094), (0.335 - 0.044, -0.066, -0.179 + 0.092), (0.335 - 0.060, -0.066, -0.179 + 0.066), (0.335 - 0.055, -0.066, -0.179 + 0.034), (0.335 - 0.038, -0.066, -0.179 + 0.022)], 0.0034, "tin", 7, fine=3)
    rows = []
    for j in range(13):
        t = j / 12
        row = []
        for i in range(11):
            u = i / 10 - 0.5
            fold = 0.0055 * math.sin(u * 15 + 0.6) * min(1.0, t * 1.6) + 0.004 * math.sin(u * 31 + 2)
            d = t * 0.215
            if d < 0.070:
                y, z = -0.062 - d, 0.0025 + abs(fold) * 0.35
            elif d < 0.090:
                q = (d - 0.070) / 0.020 * math.pi / 2; y, z = -0.132 - math.sin(q) * 0.0075, 0.0025 - (1 - math.cos(q)) * 0.010 + abs(fold) * 0.3
            else:
                y, z = -0.1395 - 0.004 - abs(fold), -0.0075 - (d - 0.090)
            row.append((-0.235 + u * (0.150 - 0.030 * t) + 0.012 * t * math.sin(u * 3), y, z - 0.179 - 0.030 * (u + 0.1) ** 2 * t * 4))
        rows.append(row)
    s.sheet(np.array(rows)[::-1], "rag", 0.0020)
    return s.build("lamp_rack")


def tail_lamp():
    """The red lamp for the last carriage. It hangs from its handle: the origin is where the hook goes."""
    s = Shape(21)
    s.here = at(0, 0, -0.342)
    b = 0.066
    s.box((b * 2 + 0.018, b * 2 + 0.018, 0.016), "lamp_black", at(0, 0, 0.010), 0.004)
    s.box((b * 2, b * 2, 0.170), "lamp_paint", at(0, 0, 0.103), 0.005)
    s.box((b * 2 + 0.008, b * 2 + 0.008, 0.007), "lamp_black", at(0, 0, 0.189), 0.002)
    ring = lambda h, z: [(-h, -h, z), (h, -h, z), (h, h, z), (-h, h, z), (-h, -h, z)]
    s.grid(np.array([ring(b + 0.002, 0.192), ring(0.044, 0.222), ring(0.036, 0.226)]), "lamp_black", wrap=True)
    s.poly(ring(0.036, 0.226)[:-1], "lamp_black", (0, 0, 1))
    s.lathe([(0.0420, 0.2262), (0.0400, 0.2300), (0.0345, 0.2310), (0.0345, 0.2360), (0.0300, 0.238), (0.0300, 0.248), (0.0350, 0.250), (0.0350, 0.258), (0.0300, 0.260), (0.0300, 0.268), (0.0440, 0.264), (0.0455, 0.267), (0.0400, 0.277), (0.0240, 0.286), (0, 0.289)], "lamp_black", 26)
    # The bull's eye: a brass ring and a thick red glass.
    eye = at(0, -b + 0.001, 0.108, rx=90)
    s.lathe([(0.0530, 0), (0.0535, 0.006), (0.0510, 0.011), (0.0505, 0.022), (0.0530, 0.024), (0.0530, 0.029), (0.0495, 0.0310), (0.0455, 0.0290), (0.0445, 0.0240)], "lamp_brass", 36, eye)
    s.lathe([(0.0450, 0.0235), (0.0400, 0.0285), (0.0320, 0.0330), (0.0210, 0.0366), (0.0100, 0.0384), (0, 0.0388)], "red_glass", 32, eye)
    for a in (45, 135, 225, 315):
        s.lathe([(0.0042, 0.0), (0.0036, 0.0018), (0, 0.0026)], "lamp_brass", 8, eye @ at(math.cos(math.radians(a)) * 0.0600, math.sin(math.radians(a)) * 0.0600, 0.0))
    # The little door at the side, with its hinges and knob, and the iron it is pushed down on.
    s.box((0.104, 0.004, 0.138), "lamp_paint", at(b + 0.002, 0, 0.103, rz=90), 0.0016, back=False)
    for z in (0.060, 0.146):
        s.tube([(b + 0.004, 0.054, z - 0.011), (b + 0.004, 0.054, z + 0.011)], 0.0040, "lamp_black", 8)
        s.box((0.030, 0.0025, 0.012), "lamp_black", at(b + 0.0048, 0.038, z, rz=90), 0.0008)
    s.lathe([(0.0030, 0), (0.0030, 0.006), (0.0062, 0.009), (0.0062, 0.013), (0, 0.0150)], "lamp_brass", 12, at(b + 0.003, -0.040, 0.103, ry=90))
    s.box((0.040, 0.007, 0.110), "lamp_black", at(0, b + 0.0035, 0.110), 0.002)
    for z in (0.074, 0.146):
        s.lathe([(0.0042, 0.0), (0.0036, 0.0018), (0, 0.0026)], "tin", 8, at(0, b + 0.007, z, rx=-90))
    # The bail, with a loose sleeve where the hand goes.
    s.tube([(-0.0445, 0, 0.246), (-0.0505, 0, 0.262), (-0.0500, 0, 0.292), (-0.0360, 0, 0.322), (-0.0180, 0, 0.336), (0, 0, 0.3405), (0.0180, 0, 0.336), (0.0360, 0, 0.322), (0.0500, 0, 0.292), (0.0505, 0, 0.262), (0.0445, 0, 0.246)], 0.0030, "iron", 8, fine=3)
    for k in (-1, 1):
        s.lathe([(0.0070, -0.002), (0.0070, 0.007), (0, 0.009)], "lamp_black", 10, at(k * 0.0345, 0, 0.246, ry=90 * k))
    return s.build("tail_lamp")


def handbell():
    """A bronze handbell standing on a small shelf by the way through to the trains."""
    s = Shape(22)
    s.box((0.270, 0.175, 0.020), "teak", at(0, -0.0875, -0.010), 0.004)
    s.box((0.230, 0.018, 0.110), "teak", at(0, -0.009, -0.075), 0.003, back=False)
    for x in (-0.085, 0.085):
        o = [(0.0, 0.0), (0.0, -0.100), (0.014, -0.098), (0.026, -0.070), (0.052, -0.044), (0.100, -0.030), (0.128, -0.014), (0.130, 0.0)]
        s.slab(o, 0.018, "teak_z", 0.003, place=at(x, -0.017, -0.020, rz=-90))
    b = at(0.012, -0.092, 0.0, rz=25)
    s.lathe([(0.0660, 0.003), (0.0700, 0.0), (0.0752, 0.001), (0.0765, 0.005), (0.0728, 0.013), (0.0660, 0.026), (0.0612, 0.0405), (0.0604, 0.0425), (0.0612, 0.0445), (0.0598, 0.0475), (0.0606, 0.0495), (0.0560, 0.064), (0.0528, 0.080), (0.0500, 0.092), (0.0440, 0.102), (0.0320, 0.109), (0.0170, 0.1125), (0.0150, 0.116), (0.0165, 0.120), (0.0165, 0.127), (0.0125, 0.130)], "bell", 48, b)
    s.lathe([(0.0660, 0.003), (0.058, 0.03)][::-1], "dark", 24, b)
    s.lathe([(0.0125, 0.129), (0.0150, 0.135), (0.0138, 0.143), (0.0112, 0.150), (0.0126, 0.166), (0.0160, 0.190), (0.0172, 0.212), (0.0160, 0.232), (0.0125, 0.244), (0.0118, 0.250)], "handle", 24, b)
    s.lathe([(0.0128, 0.248), (0.0145, 0.252), (0.0138, 0.259), (0.0080, 0.265), (0, 0.266)], "bell", 20, b)
    return s.build("handbell")


def _bucket(s, paint, fill, tilt=None, z0=0.0):
    r0, r1, h = 0.098, 0.146, 0.245
    dent = lambda t, z: -0.030 * math.exp(-((t - 5.6) / 0.28) ** 2 - ((z - z0 - 0.07) / 0.035) ** 2)
    line = lambda z: r0 + (r1 - r0) * z / h
    s.lathe([(0, z0 + 0.008), (r0 - 0.006, z0 + 0.008), (r0 - 0.004, z0), (r0 + 0.002, z0), (r0 + 0.003, z0 + 0.012), (line(0.05), z0 + 0.05), (line(0.10), z0 + 0.10), (line(0.15), z0 + 0.15), (line(0.195), z0 + 0.195), (line(0.199) + 0.0022, z0 + 0.199), (line(0.203), z0 + 0.203), (line(0.236), z0 + 0.236), (r1 + 0.0045, z0 + 0.240), (r1 + 0.0050, z0 + 0.246), (r1 + 0.0010, z0 + 0.2500), (r1 - 0.0030, z0 + 0.246)], paint, 40, dents=dent)
    s.lathe([(line(0.17) - 0.004, z0 + 0.17), (line(0.21) - 0.003, z0 + 0.21), (r1 - 0.0030, z0 + 0.246)][::-1], "zinc", 40)
    for k in (-1, 1):
        s.box((0.040, 0.004, 0.034), paint, at(k * (line(0.215) + 0.0025), 0, z0 + 0.216, ry=k * 11, rz=90), 0.001)
        s.lathe([(0.0055, 0), (0.0045, 0.0035), (0, 0.0045)], "iron", 9, at(k * (line(0.222) + 0.004), 0, z0 + 0.222, ry=90 * k))
    a = tilt
    bail = []
    for t in np.linspace(0, math.pi, 25):
        x, up = math.cos(t) * (r1 + 0.007), math.sin(t) * 0.150
        bail.append((x, -up * math.sin(math.radians(a)), z0 + 0.222 + up * math.cos(math.radians(a))))
    s.tube(bail, 0.0038, "iron", 8)
    rows = []
    level = 0.196 if fill == "sand" else 0.204
    for j in range(9):
        q = 1 - j / 8; row = []
        for i in range(29):
            t = TAU * i / 28; rr = q * (line(level) - 0.003)
            up = 0.020 * (1 - q * q) + 0.005 * math.sin(t * 2 + q * 5) * q * (1 - q) * 4 if fill == "sand" else 0.0
            row.append((math.cos(t) * rr, math.sin(t) * rr, z0 + level + up))
        rows.append(row)
    s.grid(np.array(rows), fill, wrap=True)


def fire_buckets():
    """An iron stand for three red buckets of sand. Two of them hang there."""
    s = Shape(23)
    tall = 0.92
    for k in (-1, 1):
        x = k * 0.52
        s.tube([(x, 0, 0.012), (x, 0, 0.30), (x, 0, 0.62), (x, 0, tall)], 0.0150, "green_iron", 10)
        s.tube([(x, -0.190, 0.013), (x, -0.10, 0.016), (x, 0, 0.018), (x, 0.10, 0.016), (x, 0.190, 0.013)], 0.0125, "green_iron", 9)
        for y in (-1, 1):
            s.tube([(x, y * 0.140, 0.020), (x, y * 0.075, 0.110), (x, y * 0.010, 0.215)], 0.0080, "green_iron", 7)
        s.lathe([(0.0150, 0), (0.0215, 0.006), (0.0245, 0.020), (0.0190, 0.034), (0.0080, 0.041), (0, 0.042)], "green_iron", 14, at(x, 0, tall))
    s.tube([(-0.52, 0, tall - 0.045), (0, 0, tall - 0.048), (0.52, 0, tall - 0.045)], 0.0125, "green_iron", 10)
    for x in (-0.34, 0.0, 0.34):
        s.tube([(x, 0.004, tall - 0.0355), (x, -0.012, tall - 0.034), (x, -0.0165, tall - 0.048), (x, -0.010, tall - 0.066), (x, 0.004, tall - 0.080), (x, 0.013, tall - 0.095), (x, 0.004, tall - 0.110), (x, -0.012, tall - 0.103)], 0.0044, "iron", 7, fine=2)
    keep = s.here
    for x, turn in ((-0.34, 7), (0.0, -4)):
        s.here = keep @ at(x, 0.002, tall - 0.108)
        _bucket(s, "bucket_red" if x == 0 else "bucket_red_left", "sand", 0, -0.372)
    s.here = keep
    return s.build("fire_buckets")


def water_bucket():
    """The third bucket. Its sand has been tipped out beside it, and there is water in it."""
    s = Shape(24)
    _bucket(s, "bucket_red_low", "water", 68)
    rows = []
    for j in range(8):
        q = 1 - j / 7; row = []
        for i in range(27):
            t = TAU * i / 26
            edge = 0.150 * (1 + 0.16 * math.sin(2 * t + 0.4) + 0.08 * math.sin(5 * t + 1.1))
            rr = edge * q
            row.append((0.300 + math.cos(t) * rr * 1.15, 0.045 + math.sin(t) * rr * 0.85, 0.070 * (3 * (1 - q) ** 2 - 2 * (1 - q) ** 3) * (0.55 + 0.45 * (1 - q)) * (1 - 0.10 * q * math.sin(3 * t)) + 0.001))
        rows.append(row)
    s.grid(np.array(rows), "sand", wrap=True)
    return s.build("water_bucket", 50)


def parcel_crate():
    """A packing case, corded for the goods van."""
    s = Shape(25)
    lx, ly, h = 0.66, 0.44, 0.42
    r = s.rng
    s.box((lx - 0.05, ly - 0.05, h - 0.05), "dark", at(0, 0, h / 2), 0.0)
    boards = 4
    step = h / boards
    for k in (-1, 1):
        for i in range(boards):
            z = (i + 0.5) * step
            s.box((lx, 0.018, step - 0.005 - abs(r.normal(0, 0.0012))), "deal_x", at(r.normal(0, 0.0015), k * (ly / 2 - 0.009), z, rx=r.normal(0, 0.4), ry=r.normal(0, 0.25), rz=0 if k < 0 else 180), 0.003, back=False)
            s.box((ly - 0.036, 0.018, step - 0.005 - abs(r.normal(0, 0.0012))), "deal_y", at(k * (lx / 2 - 0.009), 0, z, ry=0, rx=0, rz=90 * k), 0.003, back=False)
        for x in (-1, 1):
            s.box((0.062, 0.017, h - 0.004), "deal_z", at(k * (lx / 2 + 0.0085), x * (ly / 2 - 0.045), h / 2, rz=90 * k, rx=0), 0.003, back=False)
            for z in (0.030, 0.135, 0.240, 0.345):
                s.lathe([(0.0040, 0), (0.0034, 0.0010), (0, 0.0014)], "iron", 7, at(k * (lx / 2 + 0.0170), x * (ly / 2 - 0.045) + r.normal(0, 0.006), z + 0.02, ry=90 * k))
    lid = 4
    for i in range(lid):
        w = ly / lid
        s.box((lx + 0.034, w - 0.005, 0.018), "deal_x", at(r.normal(0, 0.002), -ly / 2 + (i + 0.5) * w, h + 0.009, rz=r.normal(0, 0.25), ry=r.normal(0, 0.12)), 0.003)
        for x in (-1, 1):
            s.lathe([(0.0040, 0), (0.0034, 0.0010), (0, 0.0014)], "iron", 7, at(x * (lx / 2 - 0.012), -ly / 2 + (i + 0.5) * w + r.normal(0, 0.010), h + 0.0180))
    # Two turns of rope and one lengthways, hitched on top where they cross.
    t = h + 0.0215; e = 0.0065
    for x in (-0.252, 0.256):
        y = ly / 2
        ring = [(x, -y - e, 0.06), (x + 0.004, -y - e, 0.22), (x, -y - e, h - 0.01), (x, -y - 0.002, h + 0.012), (x, -y + 0.018, t), (x + 0.005, 0, t + 0.0005), (x, y - 0.018, t), (x, y + 0.002, h + 0.012), (x, y + e, h - 0.01), (x - 0.003, y + e, 0.22), (x, y + e, 0.06), (x, y + 0.002, 0.004), (x, 0, 0.004), (x, -y - 0.002, 0.004)]
        s.tube(ring, 0.0062, "hemp", 8, closed=True)
    x1 = lx / 2 + 0.017; x0 = lx / 2 + 0.006
    s.tube([(-x0 + 0.02, -0.02, 0.004), (-x0, -0.02, 0.030), (-x0 - 0.001, -0.02, h - 0.045), (-x1 - e, -0.02, h - 0.004), (-x1 - 0.003, -0.02, h + 0.017), (-x1 + 0.022, -0.02, t + 0.001), (-0.280, -0.020, t + 0.003), (-0.252, -0.018, t + 0.012), (-0.225, -0.019, t + 0.003), (0.0, -0.022, t),
            (0.228, -0.020, t + 0.003), (0.256, -0.019, t + 0.012), (0.284, -0.020, t + 0.003), (x1 - 0.022, -0.02, t + 0.001), (x1 + 0.003, -0.02, h + 0.017), (x1 + e, -0.02, h - 0.004), (x0 + 0.001, -0.02, h - 0.045), (x0, -0.02, 0.030), (x0 - 0.02, -0.02, 0.004)], 0.0060, "hemp", 8)
    k = np.array([0.256, -0.020, t + 0.012])
    s.lathe([(0, -0.012), (0.0125, -0.008), (0.0155, 0.0), (0.0110, 0.0085), (0, 0.0115)], "hemp", 11, at(*k, rx=20, ry=35))
    s.tube([k, k + [0.030, -0.028, 0.004], k + [0.050, -0.060, -0.006], k + [0.047, -0.092, -0.0055]], [0.0060, 0.0060, 0.0058, 0.0075], "hemp", 7, fine=2)
    s.tube([k, k + [-0.024, -0.034, 0.002], k + [-0.056, -0.052, -0.006]], [0.0060, 0.0060, 0.0076], "hemp", 7, fine=2)
    for i in range(16):
        z = step * r.integers(1, 4) + r.normal(0, 0.001); x = r.choice([-1, 1]) * r.uniform(0.17, 0.31); d = r.uniform(0.012, 0.034)
        s.tube([(x, -ly / 2 + 0.012, z), (x + r.normal(0, 0.006), -ly / 2 - d * 0.5, z + 0.001), (x + r.normal(0, 0.012), -ly / 2 - d, z - r.uniform(0.004, 0.018))], [0.0011, 0.0011, 0.0008], "straw", 3)
    return s.build("parcel_crate")


HOME = [writing_board, ink_and_pen, school_bag, hand_fan, low_stool, tiffin, rolled_dhurrie]
STATION = [lamp_rack, tail_lamp, handbell, fire_buckets, water_bucket, parcel_crate]
# More texels for what is small or looked at closely, fewer for what is large and plain.
WEIGHTS = {"ink_and_pen": 2.6, "tiffin": 1.55, "hand_fan": 1.55, "writing_board": 1.25, "school_bag": 1.15, "low_stool": 1.10, "rolled_dhurrie": 0.80,
           "tail_lamp": 1.65, "handbell": 1.35, "lamp_rack": 1.05, "fire_buckets": 0.80, "water_bucket": 0.90, "parcel_crate": 1.10}
