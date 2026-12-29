extends SceneTree
## Writes down what stands still in the family's quarter and on the station road, as the game itself puts it
## up: every triangle in world space and the share of light its surface gives back. tools/light/bake.c reads it.
##
##   godot --path . --script res://tools/light/export_world.gd -- /ABSOLUTE/world.bin [amritsar]
##
## It needs a display, or xvfb-run. Without one Godot keeps no places for the many of a kind (MultiMesh): every far
## house would stand at the origin, which is the family's yard.
##
## Left out: people, animals, the train, leaves of trees counted as half open, and whatever belongs to one month or one
## morning only (cloth on the line, bedding, luggage). The light in the volume must be true on every day.
## File: "PJW1", int32 count, then per triangle 9 float32 corners, 3 float32 albedo (linear), 1 float32 openness.

const Settings := preload("res://scripts/core/settings.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const LahoreStage := preload("res://scripts/world/lahore_stage.gd")

const East := preload("res://scripts/world/east.gd")

var limits := AABB(Vector3(-75, -3, -75), Vector3(150, 40, 165))
## Mean linear albedo where a shader reckons its own colour; measured on the finished pictures' unlit pass or read off its constants.
const OWN := {
	"lahori_wall": Color(0.95, 0.95, 0.95), "brick_lane": Color(0.27, 0.19, 0.13), "trodden": Color(0.36, 0.27, 0.18),
	"painted_wood": Color(0.88, 0.86, 0.84), "lattice": Color(0.6, 0.6, 0.6), "earth_wall": Color(0.45, 0.33, 0.21), "leaves": Color(0.10, 0.13, 0.05), "tuft": Color(0.10, 0.13, 0.05), "tree": Color(0.10, 0.13, 0.05),
	"terrace_vine": Color(0.17, 0.15, 0.06),
}

## Here the colour on a mesh's corners says how wet, worn or littered a place is; and for leaves OWN is the whole of it.
const NOT_COLOURS := ["trodden", "brick_lane", "leaves", "tuft", "paving", "terrace_vine"]

var _corners := PackedFloat32Array()
var _means := {}
var _seen := {}
var _by_shader := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Not without a display: the far houses would all stand in the yard.")
		quit(2)
		return
	RenderingServer.render_loop_enabled = false
	var file := OS.get_cmdline_user_args()[0]
	Settings.picture = 0
	Settings.picture_chosen = true
	if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "amritsar":
		limits = AABB(East.ORIGIN + Vector3(-70, -3, -85), Vector3(140, 40, 140))
		var east := East.new()
		root.add_child(east)
		east.build(false)
		await process_frame
		_walk(east, [] as Array[Node])
		var low := East.ORIGIN + Vector3(-20, -0.55, -34)
		print("BOX=\"%s %s %s  40 10 52\"" % [low.x, low.y, low.z])
	else:
		var stage := LahoreStage.new()
		root.add_child(stage)
		stage.build()
		var station := Station.new()
		await station.build(stage)
		await process_frame
		var out: Array[Node] = [stage.july, stage.august, stage.everyday, stage.lane.july, stage.lane.august, stage.blanket, stage.shoes, stage.top, station.train]
		for n: Node in [stage, station]:
			_walk(n, out)
	var count := _corners.size() / 13
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_buffer("PJW1".to_ascii_buffer())
	f.store_32(count)
	f.store_buffer(_corners.to_byte_array())
	f.close()
	print("WORLD %d triangles -> %s" % [count, file])
	# The yard is open to the sky, and the child is up and down in it all day.
	var over := 0
	for i in count:
		var k := i * 13
		if _corners[k + 1] > 3.6 and absf(_corners[k]) < 1.5 and absf(_corners[k + 2]) < 1.5:
			over += 1
	print("  %d triangles hang over the middle of the yard" % over)
	for k: String in _by_shader:
		var mean: Vector3 = _by_shader[k][1] / maxf(_by_shader[k][2], 0.001)
		print("  %-16s %8d triangles %9.0f m2  gives back (%.3f, %.3f, %.3f)%s" % [k, _by_shader[k][0], _by_shader[k][2], mean.x, mean.y, mean.z,
				"  <- greener than red: is that right?" if mean.y > mean.x else ""])
	OS.delay_msec(50)
	quit()


func _walk(n: Node, out: Array[Node]) -> void:
	if n in out or n is CharacterBody3D or (n is Node3D and not (n as Node3D).visible and not n is CollisionObject3D):
		return
	var script: Script = n.get_script()
	if script != null and script.resource_path.get_file() in ["person.gd", "crowd.gd", "train.gd", "figure.gd", "air.gd", "lane_air.gd"]:
		return
	if n is MeshInstance3D and n.mesh != null:
		_mesh(n.mesh, n.global_transform, n)
	elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
		for i in n.multimesh.instance_count:
			_mesh(n.multimesh.mesh, n.global_transform * n.multimesh.get_instance_transform(i), n)
	for child in n.get_children():
		_walk(child, out)


func _mesh(mesh: Mesh, at: Transform3D, n: GeometryInstance3D) -> void:
	if not limits.intersects(at * mesh.get_aabb()) or mesh.get_aabb().size.length() > 400.0:
		return
	for s in mesh.get_surface_count():
		var m: Material = n.material_override
		if m == null and n is MeshInstance3D:
			m = n.get_active_material(s)
		if m == null:
			m = mesh.surface_get_material(s)
		var base := _albedo(m)
		if base.a <= 0.0:
			continue
		if not _seen.has([mesh, s]):
			_seen[[mesh, s]] = mesh.surface_get_arrays(s)
		var a: Array = _seen[[mesh, s]]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var tint: Variant = a[Mesh.ARRAY_COLOR]
		var tinted: bool = tint is PackedColorArray and (tint as PackedColorArray).size() == v.size() and m is ShaderMaterial and not _name_of(m) in NOT_COLOURS
		var ix: Variant = a[Mesh.ARRAY_INDEX]
		var first := _corners.size()
		var order: PackedInt32Array = ix if ix is PackedInt32Array and not (ix as PackedInt32Array).is_empty() else PackedInt32Array(range(v.size()))
		for i in range(0, order.size() - 2, 3):
			var p := at * v[order[i]]
			var q := at * v[order[i + 1]]
			var r := at * v[order[i + 2]]
			if not limits.has_point(p) and not limits.has_point(q) and not limits.has_point(r):
				continue
			var c := base
			if tinted:
				var t: Color = tint[order[i]]
				c = Color(c.r * t.r, c.g * t.g, c.b * t.b, c.a)
			_corners.append_array(PackedFloat32Array([p.x, p.y, p.z, q.x, q.y, q.z, r.x, r.y, r.z,
				clampf(c.r, 0.02, 0.85), clampf(c.g, 0.02, 0.85), clampf(c.b, 0.02, 0.85), 1.0 - base.a]))
		var key := _name_of(m)
		if not _by_shader.has(key):
			_by_shader[key] = [0, Vector3.ZERO, 0.0]
		_by_shader[key][0] += order.size() / 3
		for k in range(first, _corners.size(), 13):
			var a0 := Vector3(_corners[k], _corners[k + 1], _corners[k + 2])
			var size := (Vector3(_corners[k + 3], _corners[k + 4], _corners[k + 5]) - a0).cross(Vector3(_corners[k + 6], _corners[k + 7], _corners[k + 8]) - a0).length() * 0.5
			_by_shader[key][1] += Vector3(_corners[k + 9], _corners[k + 10], _corners[k + 11]) * size
			_by_shader[key][2] += size


func _name_of(m: Material) -> String:
	if m is ShaderMaterial:
		return m.shader.resource_path.get_file().get_basename()
	return "none" if m == null else m.get_class()


## Alpha is the share of the surface that stops light: 0 leaves it out altogether.
func _albedo(m: Material) -> Color:
	if _means.has(m):
		return _means[m]
	var c := Color(0.3, 0.25, 0.2, 1.0)
	if m is ShaderMaterial:
		var key := _name_of(m)
		if key in ["haze_dome", "halo", "drift", "sun_shaft", "puff", "moths", "ink_outline", "birds", "thin_glass", "tin_flakes", "ash", "wake",
				"folk", "beast", "print_cloth", "cotton_quilt", "light", "hair", "sun_dust", "milk_tea", "sole", "counter_focus", "small_hands", "egret"]:
			c.a = 0.0
		elif OWN.has(key):
			c = OWN[key]
			if key == "lahori_wall" and m.get_shader_parameter("wash") is Vector3:
				var w: Vector3 = m.get_shader_parameter("wash")
				c = Color(c.r * w.x, c.g * w.y, c.b * w.z)
				if float(m.get_shader_parameter("brick_show") if m.get_shader_parameter("brick_show") != null else 0.4) > 1.0:
					c = Color(c.r * 0.30, c.g * 0.15, c.b * 0.10)
			if key in ["leaves", "tuft", "terrace_vine"]:
				c.a = 0.5
		else:
			c = _mean(m.get_shader_parameter("albedo_tex"))
			var t: Variant = m.get_shader_parameter("tint")
			if t is Color:
				var l: Color = (t as Color).srgb_to_linear()
				c = Color(c.r * l.r, c.g * l.g, c.b * l.b)
			if key == "lattice":
				c.a = 0.5
	elif m is BaseMaterial3D:
		if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			c.a = 0.0
		else:
			var l: Color = m.albedo_color.srgb_to_linear()
			var t := _mean(m.albedo_texture)
			c = Color(t.r * l.r, t.g * l.g, t.b * l.b) if m.albedo_texture != null else Color(l.r, l.g, l.b)
	_means[m] = c
	return c


func _mean(t: Variant) -> Color:
	if not t is Texture2D:
		return Color(0.35, 0.27, 0.19)
	var image: Image = (t as Texture2D).get_image()
	if image == null:
		return Color(0.35, 0.27, 0.19)
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBAF)
	image.resize(32, 32, Image.INTERPOLATE_BILINEAR)
	var sum := Vector3.ZERO
	for x in 32:
		for y in 32:
			var p := image.get_pixel(x, y).srgb_to_linear()
			sum += Vector3(p.r, p.g, p.b)
	sum /= 1024.0
	return Color(sum.x, sum.y, sum.z)
