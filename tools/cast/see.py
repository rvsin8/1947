"""Grey test pictures of meshes in Blender's coordinates, for the workshop only."""
import bpy
import mathutils
import numpy as np


def z_up(v):
    v = np.asarray(v, float)
    return np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)


def y_up(v):
    v = np.asarray(v, float)
    return np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1)


def studio(w=420, h=640, samples=16):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = w, h
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.5, .55, .65, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = .55
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    scene.collection.objects.link(sun)
    sun.data.energy, sun.data.angle, sun.rotation_euler = 3.2, .06, (.95, .1, .7)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam


def paint(name, colour, rough=.8):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n = m.node_tree.nodes["Principled BSDF"]
    n.inputs["Base Color"].default_value = (*colour, 1)
    n.inputs["Roughness"].default_value = rough
    return m


def shoot(cam, path, eye, look, lens=85):
    """eye and look in the game's axes."""
    e, l = (mathutils.Vector((p[0], -p[2], p[1])) for p in (eye, look))
    cam.location, cam.data.lens = e, lens
    cam.rotation_euler = (l - e).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def mesh(name, v, faces, colour=None, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(z_up(v).tolist(), [], [list(dict.fromkeys(q)) for q in np.asarray(faces).tolist()])
    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if colour is not None:
        me.materials.append(paint(name, colour))
    return ob
