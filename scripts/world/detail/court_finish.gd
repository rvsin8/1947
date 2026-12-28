extends RefCounted
## Fitted after Dress, before Gather. Keep all changes local to this house.
## The court kit stays in the static batch, the pull plates ride on the two leaves
## and the lit glass belongs to the July set.

const Craft := preload("res://scripts/world/detail/craft.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")

const LIME := Color(0.68, 0.55, 0.39)
const WASH := Color(0.16, 0.23, 0.21)
const CLAY := Color(0.32, 0.135, 0.066)


static func dress(stage: Node3D) -> void:
	var court: Node3D = stage.get_node("Courtyard")
	var details := Craft.new(171)
	var weave := Factory.material("weave").duplicate() as ShaderMaterial
	weave.set_shader_parameter("tile", Vector2(0.195, 0.175))
	weave.set_shader_parameter("relief", 0.76)
	for piece: Node3D in court.get_children():
		var made: Array = piece.get_meta("made_of", [])
		if made.is_empty():
			continue
		match made[0]:
			"wall":
				if piece.position.x > 0:
					_niche(details, piece, stage.radio_pos.z)
			"manji":
				if piece.position.y == 0.0:
					_bed(details, piece, made[1], weave)
			"ghara":
				if made[1].get("stuff") == "brass":
					var k: float = made[1].get("scale", 1.0)
					details.ring("brassware", piece.position + Vector3.UP * 0.446 * k,
							Vector3.UP, 0.106 * k, 0.0045, Color.WHITE, 48)
	fit_radio(stage.everyday.get_node("radio"), true)
	fit_radio(stage.august.get_node("radio"), false)
	_threshold(details, stage)
	details.hang(court, "Handwork", 0.0, false)


## The east wall has had a thin coat of lime. A little brick still shows through.
## Work in the plane of the shelf, x across the opening, +z into the room.
static func _niche(kit: Craft, wall: Node3D, along: float) -> void:
	var plaster := wall.get_node("wall") as MeshInstance3D
	var washed := plaster.material_override.duplicate() as ShaderMaterial
	washed.set_shader_parameter("brick_show", 0.32)
	washed.set_shader_parameter("relief", 0.31)
	washed.set_shader_parameter("coat", Color(0.81, 0.75, 0.65, 0.28))
	plaster.material_override = washed
	kit.here = Craft.place(4.5, 1.02, along, Vector3(0, -90, 0))
	# Rubbed lime fillets, each with a broken brush line on the inside.
	for s: float in [-1.0, 1.0]:
		kit.box("matt", Vector3(s * 0.537, 0.392, 0.0), Vector3(0.087, 0.704, 0.048), LIME)
		var x := s * 0.522
		kit.wire("matt", [Vector3(x, 0.046, 0.024), Vector3(x + 0.002, 0.37, 0.024),
				Vector3(x, 0.73, 0.024)], 0.009, WASH)
		for y: float in [0.116, 0.635]:
			kit.box("matt", Vector3(s * 0.552, y, 0.024), Vector3(0.024, 0.024, 0.009), CLAY, Vector3(0, 0, 45))
		# Two short, chamfered wooden brackets let the shelf stand proud.
		kit.pole("timber", [Vector3(s * 0.413, -0.148, -0.013), Vector3(s * 0.413, -0.06, 0.022),
				Vector3(s * 0.413, -0.014, 0.037)], [0.022, 0.035, 0.048], 8)
	kit.box("matt", Vector3(0, -0.036, 0), Vector3(1.15, 0.076, 0.032), LIME * 0.86)
	kit.box("matt", Vector3(0, -0.057, 0.017), Vector3(1.14, 0.013, 0.009), WASH)
	kit.here = Transform3D.IDENTITY


## The same glass and needle in both months. A little amber falls away near
## the bezel. The outer mesh remains rigid with the set under both renderers.
static func fit_radio(radio: Node3D, on: bool) -> void:
	var glass := radio.get_node("dial" if on else "dull_glass") as MeshInstance3D
	var face := Craft.new(19)
	face.stiff = true
	var rows := []
	for y: float in [0.283, 0.268, 0.242, 0.21, 0.187]:
		var row := []
		for x: float in [0.060, 0.077, 0.132, 0.2, 0.224]:
			row.append(Vector3(x, y, 0.1078))
		rows.append(row)
	face.sheet("glass", rows)
	var arrays: Array = face.meshes()["glass"].surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in colors.size():
		var point: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		var offset := Vector2((point.x - 0.136) / 0.1, (point.y - 0.244) / 0.062)
		colors[i] = Color(1.0, 0.98, 0.92, 0).lerp(Color(0.57, 0.33, 0.18, 0), smoothstep(0.46, 1.15, offset.length()))
	arrays[Mesh.ARRAY_COLOR] = colors
	_replace(glass, arrays)
	if on:
		var warm := glass.material_override.duplicate() as ShaderMaterial
		warm.set_shader_parameter("tint", Color(1.0, 0.67, 0.28))
		warm.set_shader_parameter("glow", 1.26)
		glass.material_override = warm
	# Brass return at each end of the scale, matching the original horizontal trim.
	var trim := Craft.new(20)
	trim.stiff = true
	for x: float in [0.058, 0.226]:
		trim.box("brass", Vector3(x, 0.235, 0.108), Vector3(0.009, 0.10, 0.010))
	for x: float in [0.08, 0.142, 0.204]:
		trim.ring("brass", Vector3(x, 0.105, 0.127), Vector3.BACK, 0.0163, 0.0024, Color.WHITE, 20)
	trim.hang(radio, "Bezel")


## Dark bindings at the ends, sun-bleached cord in the middle. Preserve the
## original sag, the open lacing, and the spread on the child's own bed.
static func _bed(kit: Craft, bed: Node3D, spec: Dictionary, weave: ShaderMaterial) -> void:
	var web := bed.get_node("weave") as MeshInstance3D
	web.material_override = weave
	var arrays := web.mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in colors.size():
		var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		var edge := minf(p.x + 0.96, 0.62 - p.x)
		var binding := 1.0 - smoothstep(0.0, 0.125, edge)
		colors[i] = kit.vary(0.035).lerp(Color(0.32, 0.39, 0.38), binding * 0.8)
	arrays[Mesh.ARRAY_COLOR] = colors
	_replace(web, arrays)
	var high: float = spec.get("high", 0.44)
	kit.here = bed.transform
	for s: float in [-1.0, 1.0]:
		for end: float in [-0.96, 0.96]:
			var foot := Vector3(end, 0.0, 0.51 * s)
			# Turned collars just under the cap and above the foot.
			kit.ring("timber", foot + Vector3.UP * 0.505, Vector3.UP, 0.055, 0.006, Color(0.47, 0.37, 0.28), 28)
			kit.ring("timber", foot + Vector3.UP * 0.174, Vector3.UP, 0.043, 0.006, Color(0.51, 0.39, 0.29), 28)
		# The cord turns under the near rail. Three knots secure each end.
		for z: float in [0.35, 0.375, 0.40]:
			kit.ring("rope", Vector3(-0.96, high + 0.006, s * z), Vector3.BACK, 0.04, 0.009, Color(0.8, 0.7, 0.58), 18)
	kit.here = Transform3D.IDENTITY


static func _threshold(kit: Craft, stage: Node3D) -> void:
	var door: Node3D = stage.lane.home_door
	# Areas rubbed clean by thumbs and the backs of the iron rings. Parent
	# each to its own leaf, so the door is still free to swing either way.
	for leaf: Node3D in door.get_children():
		var made: Array = leaf.get_meta("made_of", [])
		if made.is_empty() or made[0] != "door_leaf":
			continue
		var hand := Vector3(float(made[1]["wide"]) * 0.88, 0.05 + float(made[1]["tall"]) * 0.5, 0.0)
		var plate := Craft.new(11)
		plate.steady = true
		for s: float in [-1.0, 1.0]:
			var centre := hand + Vector3(0.0, 0.0, s * 0.038)
			plate.turned("brassware", Transform3D(Basis(Vector3.RIGHT, s * PI * 0.5), centre),
					[[0.0, 0.001], [0.041, 0.001], [0.039, 0.004], [0.03, 0.005], [0.0, 0.005]], 18, Color(0.53, 0.45, 0.33))
			plate.ring("brassware", centre + Vector3(0, 0, s * 0.006), Vector3.BACK, 0.034, 0.0025, Color.WHITE, 20)
		plate.hang(leaf, "PullPlates", 0, false)
	# Brick ends show through the lime at the two lower exterior corners.
	kit.here = Craft.place(-4.94, 0, door.position.z, Vector3(0, -90, 0))
	for s: float in [-1.0, 1.0]:
		for i in (2 if s < 0 else 3):
			var length := kit.rng.randf_range(0.086, 0.19)
			kit.box("matt", Vector3(s * (0.62 + 0.5 * length), 0.066 + 0.062 * i, -0.004),
					Vector3(length, 0.056, 0.034), kit.vary(0.15, CLAY), Vector3(0, 0, s * 1.5), 0.009)
	kit.here = Transform3D.IDENTITY
	# Swept earth has a built-in channel for the grainless, much-walked
	# path. Paint on that very surface so there is no second plane to flicker.
	for floor_node: Node3D in stage.get_node("Detail").get_children():
		if floor_node.position.is_zero_approx() and floor_node.has_node("ground"):
			var ground := floor_node.get_node("ground") as MeshInstance3D
			if ground.mesh.get_aabb().size.x > 10.0:
				continue
			var arrays := ground.mesh.surface_get_arrays(0)
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i in colors.size():
				var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
				var run := p.x + 4.50
				var side := p.z - door.position.z + 0.105 * run * run
				var worn := (1.0 - smoothstep(0.27, 0.70, absf(side))) * (1.0 - smoothstep(0.65, 2.2, run))
				colors[i].g = maxf(colors[i].g, worn)
				colors[i].b *= 1.0 - worn
			arrays[Mesh.ARRAY_COLOR] = colors
			_replace(ground, arrays)


## Factory meshes are cached. One local copy keeps the other houses untouched.
static func _replace(part: MeshInstance3D, arrays: Array) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	part.mesh = mesh
