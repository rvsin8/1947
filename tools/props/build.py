"""Makes the props: python3 tools/props/build.py [home] [station]

Needs bpy 5.3.0, numpy, scipy and Pillow (pip install bpy==5.3.0 numpy scipy pillow). Writes
  assets/meshes/props/<name>.glb                  three levels of detail each
  assets/textures/detail/props/<atlas>*.webp      colour, normal and ORM
  tools/props/measured.json                       sizes and triangles, read by manifest.py
The same scripts give the same shapes: every chance in them has a fixed seed."""
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy
import numpy as np
from PIL import Image

import kit
import patterns
import props

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
MESHES = os.path.join(ROOT, "assets", "meshes", "props")
TEXTURES = os.path.join(ROOT, "assets", "textures", "detail", "props")
SIZE = int(os.environ.get("PROPS_SIZE", 2048))
# Share of the triangles that the second and third level keep, and the fewest they go down to.
LESS = (0.42, 0.13)
LEAST = (160, 60)


def make(atlas):
    began = time.time()
    kit.reset()
    getattr(props, atlas + "_materials")()
    made = [f() for f in getattr(props, atlas.upper())]
    used, ground = kit.pack(made, props.WEIGHTS, 4.0 / SIZE)
    per_metre = SIZE * (used / ground) ** 0.5
    print("%s: %d props, %.0f%% of the atlas used, %.0f texels per metre on average (%.0f s)" % (atlas, len(made), used * 100, per_metre, time.time() - began), flush=True)
    pics = kit.bake(made, SIZE)
    print("baked (%.0f s)" % (time.time() - began), flush=True)
    save(atlas, pics)
    note = {}
    for ob in made:
        name = ob.name
        count = kit.tris(ob)
        levels = [ob]
        for k, share in enumerate(LESS):
            share = max(share, LEAST[k] / count)
            levels.append(kit.simpler(ob, share, "%s_LOD%d" % (name, k + 1)) if share < 0.95 else copy(ob, "%s_LOD%d" % (name, k + 1)))
        ob.name = name + "_LOD0"; ob.data.name = ob.name
        box = np.array([v.co[:] for v in ob.data.vertices])
        lo, hi = box.min(0), box.max(0)
        note[name] = {"atlas": atlas, "size_m": {"wide": round(float(hi[0] - lo[0]), 3), "high": round(float(hi[2] - lo[2]), 3), "deep": round(float(hi[1] - lo[1]), 3)},
                      "triangles": [kit.tris(o) for o in levels]}
        path = os.path.join(MESHES, name + ".glb")
        kit.export(levels, path, atlas)
        note[name]["glb_bytes"] = os.path.getsize(path)
        print(name, note[name], flush=True)
    return {"props": note, "atlas": {"size": SIZE, "used": round(float(used), 3), "texels_per_metre": int(round(float(per_metre)))}}


def copy(ob, name):
    c = ob.copy(); c.data = ob.data.copy(); c.name = name; c.data.name = name
    bpy.context.scene.collection.objects.link(c)
    return c


def save(atlas, pics):
    os.makedirs(TEXTURES, exist_ok=True)
    eight = lambda a: (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(eight(pics["color"])).save(os.path.join(TEXTURES, atlas + ".webp"), quality=88, method=6)
    Image.fromarray(eight(pics["normal"])).save(os.path.join(TEXTURES, atlas + "_normal.webp"), quality=92, method=6)
    orm = np.stack([pics["ao"][..., 0], pics["rough"][..., 0], pics["metal"][..., 0]], 2)
    Image.fromarray(eight(orm)).save(os.path.join(TEXTURES, atlas + "_orm.webp"), quality=88, method=6)
    for end in ("", "_normal", "_orm"):
        print(atlas + end, os.path.getsize(os.path.join(TEXTURES, atlas + end + ".webp")), flush=True)


if __name__ == "__main__":
    os.makedirs(MESHES, exist_ok=True)
    patterns.make()
    path = os.path.join(HERE, "measured.json")
    for which in sys.argv[1:] or ["home", "station"]:
        got = make(which)
        kept = json.load(open(path)) if os.path.exists(path) else {}
        kept[which] = got
        text = json.dumps(kept, indent=1, sort_keys=True)
        with open(path, "w") as f:
            f.write(text + "\n")
