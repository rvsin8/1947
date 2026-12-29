"""Heads alone, without clothes, for judging faces in the game's own shaders before a whole figure is made.

python3 bust.py PICTURES OUT who ...   then tools/cast/studio.gd -- OUT PICTURES SHOTS who:face ...
"""
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bpy
import numpy as np

import assemble as A
import body as B
import head as H
import rig as R
import skin as S
from scipy.spatial import cKDTree


class Bust(A.Person):
    def __init__(self, name):
        self.name = self.stance = name
        self.kind, self.seated = A.kind_of(name), False
        self.b = B.Body(name)
        self.rig, self.h, self.wear = self.b.rig, H.Head(self.b), {}
        self.bones = list(R.ORDER)
        self.at = {n: (self.b.heads[n], self.b.tails[n], R.PARENT[n]) for n in R.ORDER}
        self.parts, self.w = [], {}
        up = self.b.world["head"]
        self.up = lambda v: np.asarray(v) @ up[:3, :3].T + up[:3, 3]
        self.turned = up[:3, :3]
        self.skin_tree = cKDTree(self.b.v[:13380])

    def plaits(self):
        pass

    def bangles(self):
        pass


if __name__ == "__main__":
    pictures, out = Path(sys.argv[1]), Path(sys.argv[2])
    pictures.mkdir(parents=True, exist_ok=True)
    out.mkdir(parents=True, exist_ok=True)
    for who in sys.argv[3:]:
        t0 = time.time()
        A.MATERIALS.clear()
        bpy.ops.wm.read_factory_settings(use_empty=True)
        p = Bust(who)
        S.paint(who, B.Body(who), pictures)
        p.skin()
        p.hair()
        p.face_out()
        p.closeness(rays=14)
        arm = A.skeleton(p)
        shapes = p.faces()
        for n, parts, s in (("Face", [x for x in p.parts if x.kind == "face"], shapes), ("Lashes", [x for x in p.parts if x.kind == "lash"], shapes),
                            ("Figure", [x for x in p.parts if x.kind not in ("face", "lash")], None)):
            ob = A.build(p, parts, n, s)
            ob.parent = arm
            ob.modifiers.new("Skeleton", "ARMATURE").object = arm
        bpy.ops.export_scene.gltf(filepath=str(out / (who + ".glb")), export_format="GLB", export_animations=False, export_skins=True, export_morph=True, export_morph_normal=True,
                                  export_tangents=False, export_materials="EXPORT", export_image_format="NONE", export_yup=True, export_vertex_color="ACTIVE",
                                  export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_rest_position_armature=True)
        print(who, "bust", round(time.time() - t0, 1), "s", flush=True)
