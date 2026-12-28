"""A quick look at the bare heads, for judging shapes only. python3 clay.py OUT [who ...]"""
import sys
from pathlib import Path
import bpy
import numpy as np
sys.path.insert(0, str(Path(__file__).parent))
import mh
from people import PEOPLE

out, who = sys.argv[1], sys.argv[2:] or list(PEOPLE)
base = mh.Base()
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 380, 460
world = bpy.data.worlds.new("w"); scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (.5, .55, .65, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = .5
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); scene.collection.objects.link(sun)
sun.data.energy = 3; sun.data.angle = .1; sun.rotation_euler = (.9, .1, .6)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam
cam.data.lens = 85
clay = bpy.data.materials.new("clay"); clay.use_nodes = True
clay.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.42, .25, .16, 1)
clay.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .55
white = bpy.data.materials.new("eye"); white.use_nodes = True
white.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.6, .55, .5, 1)
for name in who:
    v = mh.shape(base, PEOPLE[name])
    eyes = [v[base.verts("helper-%s-eye" % s)] for s in "lr"]
    mid = (eyes[0].mean(0) + eyes[1].mean(0)) / 2
    skin = base.verts("body")
    print(name, "height %.3f" % ((v[skin, 1].max() - v[skin, 1].min()) / 10), "eyes", mid.round(3), "apart %.3f" % ((eyes[0].mean(0) - eyes[1].mean(0))[0] / 10))
    made = []
    for group, m in ((("body",), clay), (("helper-l-eye", "helper-r-eye"), white)):
        f = base.f[base.faces(*group)]
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1) / 10, [], [list(dict.fromkeys(q)) for q in f.tolist()])
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        ob = bpy.data.objects.new(name, mesh); scene.collection.objects.link(ob); mesh.materials.append(m)
        ob.modifiers.new("s", "SUBSURF").render_levels = 1
        made.append(ob)
    at = mid / 10
    for view, way in (("front", (-.13, .02, 1.0)), ("side", (.85, .0, .55))):
        import mathutils
        eye = mathutils.Vector((at[0] + way[0] * .95, -(at[2] - .06 + way[2] * .95), at[1] - .02 + way[1]))
        look = mathutils.Vector((at[0], -(at[2] - .06), at[1] - .02))
        cam.location = eye; cam.rotation_euler = (look - eye).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = "%s/%s_%s.png" % (out, name, view)
        bpy.ops.render.render(write_still=True)
    for ob in made:
        bpy.data.objects.remove(ob)
