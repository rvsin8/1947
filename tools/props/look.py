"""A quick look at props before baking: python3 tools/props/look.py OUT.png name [name ...]"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, kit, props
from mathutils import Vector
out, names = sys.argv[1], sys.argv[2:]
for name in names:
    kit.reset(); props.home_materials(); props.station_materials()
    ob = getattr(props, name)()
    print(name, "tris", kit.tris(ob), "size", [round(x, 3) for x in ob.dimensions], flush=True)
    s = bpy.context.scene; bb = [Vector(c) for c in ob.bound_box]; mid = sum(bb, Vector()) / 8; r = max(ob.dimensions)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam
    cam.data.lens = 60; cam.location = mid + Vector((0.55, -1.75, 0.75)).normalized() * r * 2.25
    cam.rotation_euler = (mid - cam.location).to_track_quat("-Z", "Y").to_euler(); cam.data.clip_start = 0.01
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.collection.objects.link(sun); sun.data.energy = 3.4; sun.data.angle = 0.03; sun.rotation_euler = (math.radians(48), 0, math.radians(-35))
    s.world = bpy.data.worlds.new("w"); s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.66, 0.56, 1); s.world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    s.render.resolution_x = 560; s.render.resolution_y = 560; s.cycles.samples = 20; s.render.filepath = out.replace(".png", "_" + name + ".png"); s.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
