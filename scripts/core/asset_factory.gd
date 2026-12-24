extends RefCounted
## Loads assets/meshes/<name>.glb when present; otherwise builds a stylized multi-part mesh.
## Use via: const AssetFactory := preload("res://scripts/core/asset_factory.gd")

const GOUACHE: Shader = preload("res://shaders/gouache.gdshader")
const MESH_DIR := "res://assets/meshes/"

# Palette (limewash, brick, wood, indigo accents).
const LIMEWASH := Color(0.90, 0.84, 0.70)
const LIMEWASH_WARM := Color(0.92, 0.78, 0.58)
const BRICK := Color(0.66, 0.36, 0.25)
const EARTH := Color(0.62, 0.50, 0.37)
const WET_EARTH := Color(0.42, 0.33, 0.27)
const WOOD := Color(0.42, 0.26, 0.15)
const DARK_WOOD := Color(0.26, 0.15, 0.09)
const CLAY := Color(0.72, 0.38, 0.24)
const ROPE := Color(0.80, 0.68, 0.45)
const INDIGO := Color(0.20, 0.24, 0.48)
const BRASS := Color(0.78, 0.60, 0.22)

static var _mat_cache: Dictionary = {}


static func material(color: Color, opts: Dictionary = {}) -> ShaderMaterial:
	var key := "%s|%s" % [color.to_html(), str(opts)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = GOUACHE
	m.set_shader_parameter("albedo", color)
	for k in opts:
		m.set_shader_parameter(k, opts[k])
	_mat_cache[key] = m
	return m


static func part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, opts: Dictionary = {}, part_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material(color, opts)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if part_name != "":
		mi.name = part_name
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, color: Color, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, opts: Dictionary = {}, part_name: String = "") -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return part(parent, m, color, pos, rot_deg, opts, part_name)


static func cyl(parent: Node3D, r_top: float, r_bottom: float, h: float, color: Color,
		pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, opts: Dictionary = {},
		segments: int = 16) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = h
	m.radial_segments = segments
	m.rings = 1
	return part(parent, m, color, pos, rot_deg, opts)


static func sphere(parent: Node3D, radius: float, height: float, color: Color,
		pos: Vector3 = Vector3.ZERO, opts: Dictionary = {}) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 20
	m.rings = 10
	return part(parent, m, color, pos, Vector3.ZERO, opts)


static func torus(parent: Node3D, inner: float, outer: float, color: Color,
		pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 16
	m.ring_segments = 8
	return part(parent, m, color, pos, rot_deg)


## True if a hand-made .glb exists for this asset name.
static func has_glb(asset_name: String) -> bool:
	return ResourceLoader.exists(MESH_DIR + asset_name + ".glb")


static func create(asset_name: String, params: Dictionary = {}) -> Node3D:
	if has_glb(asset_name):
		var scene := load(MESH_DIR + asset_name + ".glb") as PackedScene
		if scene != null:
			var holder := Node3D.new()
			holder.name = asset_name
			holder.add_child(scene.instantiate())
			return holder
	var root := Node3D.new()
	root.name = asset_name
	match asset_name:
		"rooftop_house":
			_build_rooftop_house(root, params)
		"brick_wall":
			_build_brick_wall(root, params)
		"courtyard_floor":
			_build_courtyard_floor(root, params)
		"carved_door":
			_build_carved_door(root)
		"manji":
			_build_manji(root)
		"ghara":
			_build_ghara(root)
		"radio_alcove":
			_build_radio_alcove(root)
		"roof_stair":
			_build_roof_stair(root, params)
		"minaret_far":
			_build_minaret_far(root)
		"smoke_plume":
			_build_smoke_plume(root, params)
		_:
			push_error("AssetFactory: unknown asset '%s'" % asset_name)
	return root


static func _build_rooftop_house(root: Node3D, p: Dictionary) -> void:
	var size: Vector3 = p.get("size", Vector3(6, 5, 6))
	var tint: Color = p.get("color", LIMEWASH)
	var seed_val: int = p.get("seed", 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var brick_opts := {"brick_amount": 0.55}
	box(root, size, tint, Vector3(0, size.y * 0.5, 0), Vector3.ZERO, brick_opts, "body")
	# Parapet ring.
	var t := 0.14
	var ph := 0.9
	var py := size.y + ph * 0.5
	box(root, Vector3(size.x, ph, t), tint, Vector3(0, py, size.z * 0.5 - t * 0.5))
	box(root, Vector3(size.x, ph, t), tint, Vector3(0, py, -size.z * 0.5 + t * 0.5))
	box(root, Vector3(t, ph, size.z - 2.0 * t), tint, Vector3(size.x * 0.5 - t * 0.5, py, 0))
	box(root, Vector3(t, ph, size.z - 2.0 * t), tint, Vector3(-size.x * 0.5 + t * 0.5, py, 0))
	# Terracotta coping line under the parapet.
	box(root, Vector3(size.x + 0.12, 0.1, size.z + 0.12), BRICK, Vector3(0, size.y + 0.02, 0))
	# Stair-head room (mumti) with a small shaded door.
	var mx := rng.randf_range(-size.x * 0.25, size.x * 0.25)
	var mz := rng.randf_range(-size.z * 0.25, size.z * 0.25)
	box(root, Vector3(1.6, 2.2, 1.6), LIMEWASH_WARM, Vector3(mx, size.y + 1.1, mz), Vector3.ZERO, brick_opts, "mumti")
	box(root, Vector3(0.7, 1.5, 0.05), DARK_WOOD, Vector3(mx, size.y + 0.85, mz + 0.82))
	box(root, Vector3(1.8, 0.12, 1.8), BRICK, Vector3(mx, size.y + 2.26, mz))
	# Clay water pot on the roof edge.
	cyl(root, 0.16, 0.22, 0.45, CLAY, Vector3(-size.x * 0.3, size.y + 0.23, size.z * 0.3))
	# Clothesline: two poles and hanging cloth in muted dyes.
	var lx := size.x * 0.28
	var lz := -size.z * 0.3
	cyl(root, 0.03, 0.03, 1.5, DARK_WOOD, Vector3(lx - 1.0, size.y + 0.75, lz))
	cyl(root, 0.03, 0.03, 1.5, DARK_WOOD, Vector3(lx + 1.0, size.y + 0.75, lz))
	cyl(root, 0.008, 0.008, 2.0, ROPE, Vector3(lx, size.y + 1.35, lz), Vector3(0, 0, 90))
	var dyes: Array[Color] = [INDIGO, Color(0.78, 0.55, 0.28), Color(0.62, 0.28, 0.25), Color(0.88, 0.84, 0.74)]
	for i in 3:
		var c: Color = dyes[(i + seed_val) % dyes.size()]
		box(root, Vector3(0.45, 0.7, 0.02), c, Vector3(lx - 0.6 + i * 0.6, size.y + 0.97, lz))
	# Shuttered windows on the long faces.
	for side in [-1, 1]:
		for i in 2:
			var wx := -size.x * 0.25 + i * size.x * 0.5
			box(root, Vector3(0.7, 1.0, 0.06), DARK_WOOD, Vector3(wx, size.y * 0.62, side * (size.z * 0.5 + 0.02)))


static func _build_brick_wall(root: Node3D, p: Dictionary) -> void:
	var size: Vector3 = p.get("size", Vector3(9, 3.6, 0.23))
	var base_h := size.y * 0.35
	# Exposed thin brick below, limewash above.
	box(root, Vector3(size.x, base_h, size.z), BRICK, Vector3(0, base_h * 0.5, 0), Vector3.ZERO,
			{"brick_amount": 0.9}, "brick")
	box(root, Vector3(size.x, size.y - base_h, size.z), LIMEWASH, Vector3(0, base_h + (size.y - base_h) * 0.5, 0),
			Vector3.ZERO, {"brick_amount": 0.18, "brush_strength": 0.2}, "limewash")
	box(root, Vector3(p.get("coping_length", size.x + 0.08), 0.1, size.z + 0.1), BRICK, Vector3(0, size.y + 0.05, 0), Vector3.ZERO,
			{"brick_amount": 0.7}, "coping")


static func _build_courtyard_floor(root: Node3D, p: Dictionary) -> void:
	var size: Vector2 = p.get("size", Vector2(9, 9))
	box(root, Vector3(size.x, 0.2, size.y), EARTH, Vector3(0, -0.1, 0), Vector3.ZERO,
			{"brick_amount": 0.0, "brush_strength": 0.25, "brush_scale": 3.0}, "ground")
	# Sprinkled wet ground: darker overlapping patches.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	for i in 14:
		var r := rng.randf_range(0.7, 1.7)
		var c := cyl(root, r, r, 0.01, WET_EARTH,
				Vector3(rng.randf_range(-3.6, 3.6), 0.004 + i * 0.0003, rng.randf_range(-3.6, 3.6)),
				Vector3.ZERO, {"wetness": 0.6, "brush_strength": 0.22}, 20)
		c.name = "wet_%d" % i


static func _build_carved_door(root: Node3D) -> void:
	var w := 1.15
	var h := 2.15
	box(root, Vector3(w + 0.3, 0.2, 0.3), DARK_WOOD, Vector3(0, h + 0.1, 0), Vector3.ZERO, {}, "lintel")
	box(root, Vector3(0.15, h, 0.3), DARK_WOOD, Vector3(-w * 0.5 - 0.075, h * 0.5, 0))
	box(root, Vector3(0.15, h, 0.3), DARK_WOOD, Vector3(w * 0.5 + 0.075, h * 0.5, 0))
	box(root, Vector3(w, h, 0.08), WOOD, Vector3(0, h * 0.5, -0.04), Vector3.ZERO, {"brush_strength": 0.22}, "leaf")
	# Raised carved panels and a row of lintel notches.
	for r in 3:
		for c in 2:
			box(root, Vector3(0.38, 0.5, 0.03), DARK_WOOD,
					Vector3(-0.27 + c * 0.54, 0.5 + r * 0.62, 0.015))
	for i in 7:
		box(root, Vector3(0.08, 0.08, 0.04), WOOD, Vector3(-0.45 + i * 0.15, h + 0.1, 0.16))
	for i in 5:
		sphere(root, 0.025, 0.05, BRASS, Vector3(-0.45 + i * 0.225, 1.05, 0.04))
	torus(root, 0.025, 0.07, BRASS, Vector3(0.0, 1.05, 0.06), Vector3(90, 0, 0))


static func _build_manji(root: Node3D) -> void:
	var l := 1.9
	var w := 1.05
	var h := 0.42
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			cyl(root, 0.035, 0.05, h, DARK_WOOD, Vector3(sx * (l * 0.5 - 0.06), h * 0.5, sz * (w * 0.5 - 0.06)))
	box(root, Vector3(l, 0.07, 0.07), WOOD, Vector3(0, h + 0.02, w * 0.5 - 0.06))
	box(root, Vector3(l, 0.07, 0.07), WOOD, Vector3(0, h + 0.02, -w * 0.5 + 0.06))
	box(root, Vector3(0.07, 0.07, w - 0.19), WOOD, Vector3(l * 0.5 - 0.06, h + 0.02, 0))
	box(root, Vector3(0.07, 0.07, w - 0.19), WOOD, Vector3(-l * 0.5 + 0.06, h + 0.02, 0))
	# Woven rope: alternating strands in both directions.
	for i in 16:
		var c := ROPE if i % 2 == 0 else ROPE.darkened(0.15)
		box(root, Vector3(0.025, 0.012, w - 0.12), c, Vector3(-l * 0.5 + 0.12 + i * (l - 0.24) / 15.0, h + 0.06, 0))
	for i in 9:
		var c2 := ROPE.lightened(0.05) if i % 2 == 0 else ROPE.darkened(0.2)
		box(root, Vector3(l - 0.12, 0.012, 0.025), c2, Vector3(0, h + 0.075, -w * 0.5 + 0.1 + i * (w - 0.2) / 8.0))


static func _build_ghara(root: Node3D) -> void:
	sphere(root, 0.22, 0.40, CLAY, Vector3(0, 0.30, 0), {"brush_strength": 0.22})
	cyl(root, 0.10, 0.13, 0.12, CLAY, Vector3(0, 0.54, 0))
	torus(root, 0.085, 0.12, CLAY.darkened(0.12), Vector3(0, 0.61, 0))
	torus(root, 0.205, 0.225, INDIGO, Vector3(0, 0.33, 0))
	torus(root, 0.12, 0.17, DARK_WOOD, Vector3(0, 0.05, 0))


static func _build_radio_alcove(root: Node3D) -> void:
	# Niche frame in the wall (local +Z faces the room).
	box(root, Vector3(0.95, 0.12, 0.35), LIMEWASH_WARM, Vector3(0, 1.0, 0.05), Vector3.ZERO, {}, "sill")
	box(root, Vector3(0.12, 0.8, 0.3), LIMEWASH_WARM, Vector3(-0.5, 1.45, 0.05))
	box(root, Vector3(0.12, 0.8, 0.3), LIMEWASH_WARM, Vector3(0.5, 1.45, 0.05))
	box(root, Vector3(1.15, 0.14, 0.3), LIMEWASH_WARM, Vector3(0, 1.9, 0.05))
	box(root, Vector3(0.9, 0.8, 0.02), Color(0.10, 0.09, 0.14), Vector3(0, 1.45, -0.1), Vector3.ZERO, {}, "recess")
	# Wooden table radio: cabinet, cloth grille, lit dial, knobs, wire aerial.
	var r := Node3D.new()
	r.name = "radio"
	r.position = Vector3(0, 1.06, 0.1)
	root.add_child(r)
	box(r, Vector3(0.52, 0.34, 0.22), WOOD, Vector3(0, 0.17, 0), Vector3.ZERO, {"brush_strength": 0.2}, "cabinet")
	box(r, Vector3(0.24, 0.24, 0.02), Color(0.55, 0.45, 0.30), Vector3(-0.12, 0.17, 0.115), Vector3.ZERO, {}, "grille")
	for i in 5:
		box(r, Vector3(0.24, 0.008, 0.01), DARK_WOOD, Vector3(-0.12, 0.08 + i * 0.045, 0.128))
	box(r, Vector3(0.16, 0.1, 0.02), Color(1.0, 0.82, 0.45), Vector3(0.14, 0.24, 0.115), Vector3.ZERO,
			{"emission_amount": 0.9}, "dial")
	cyl(r, 0.03, 0.03, 0.03, BRASS, Vector3(0.09, 0.1, 0.125), Vector3(90, 0, 0))
	cyl(r, 0.03, 0.03, 0.03, BRASS, Vector3(0.2, 0.1, 0.125), Vector3(90, 0, 0))
	cyl(r, 0.004, 0.004, 0.5, DARK_WOOD, Vector3(0.1, 0.55, -0.05), Vector3(0, 0, 18))


static func _build_roof_stair(root: Node3D, p: Dictionary) -> void:
	var height: float = p.get("height", 3.6)
	var steps := 18
	var rise := height / steps
	var run := 0.26
	for i in steps:
		box(root, Vector3(0.95, rise, run), LIMEWASH_WARM.darkened(0.08),
				Vector3(0, rise * 0.5 + i * rise - 0.0, i * run), Vector3.ZERO, {"brick_amount": 0.2})
		if i > 0:
			box(root, Vector3(0.95, rise * i, run), BRICK, Vector3(0, rise * i * 0.5, i * run),
					Vector3.ZERO, {"brick_amount": 0.8})


static func _build_minaret_far(root: Node3D) -> void:
	# Generic distant silhouette only; not any specific building.
	cyl(root, 0.5, 0.8, 14.0, LIMEWASH_WARM.darkened(0.15), Vector3(0, 7, 0), Vector3.ZERO, {}, 12)
	cyl(root, 0.9, 0.9, 0.4, LIMEWASH_WARM.darkened(0.2), Vector3(0, 11.0, 0), Vector3.ZERO, {}, 12)
	sphere(root, 0.55, 1.2, LIMEWASH_WARM.darkened(0.15), Vector3(0, 14.5, 0))


static func _build_smoke_plume(root: Node3D, p: Dictionary) -> void:
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 8
	puff.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.32, 0.28, 0.30, 1.0)
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = mat
	var ps := CPUParticles3D.new()
	ps.name = "smoke"
	ps.mesh = puff
	ps.amount = 36
	ps.lifetime = float(p.get("lifetime", 22.0))
	ps.preprocess = ps.lifetime
	ps.direction = Vector3(0.25, 1.0, 0.0)
	ps.spread = 6.0
	ps.gravity = Vector3.ZERO
	ps.initial_velocity_min = float(p.get("speed", 1.4))
	ps.initial_velocity_max = float(p.get("speed", 1.4)) * 1.4
	ps.scale_amount_min = float(p.get("size", 4.0))
	ps.scale_amount_max = float(p.get("size", 4.0)) * 1.8
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.35))
	growth.add_point(Vector2(1.0, 1.0))
	ps.scale_amount_curve = growth
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.35, Color(1, 1, 1, 0.35))
	ps.color_ramp = fade
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ps.emission_sphere_radius = 1.5
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ps)
