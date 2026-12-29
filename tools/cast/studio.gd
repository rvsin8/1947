extends SceneTree
## Figures alone before a plain wall, in the light of the yard, read straight from files that are not yet in the project.
##   godot --path . --resolution 480x480 --script res://tools/cast/studio.gd -- GLBS PICTURES SHOTS who:view[:shape=0.8,...] ...
## view: face, three, profile, bust, full, back, nape, top, child. A shape is one of the face's ten (smile, worry, blink_L ...).

const Looks := preload("res://scripts/cast/looks.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Looks.workshop = args[1]
	DirAccess.make_dir_recursive_absolute(args[2])
	RenderingServer.global_shader_parameter_set("lane_force", 0.0)
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	# season.gd, "july".
	sky.sky_top_color = Color(0.70, 0.79, 0.99)
	sky.sky_horizon_color = Color(0.84, 0.85, 0.94)
	sky.ground_horizon_color = Color(0.85, 0.80, 0.83)
	sky.ground_bottom_color = Color(0.86, 0.73, 0.66)
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.background_energy_multiplier = 0.57
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36, -53, 0)
	sun.light_color = Color(1.0, 0.936, 0.827)
	sun.light_energy = 1.47
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	sun.shadow_blur = 1.6
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	root.add_child(sun)
	root.msaa_3d = Viewport.MSAA_4X
	var wall := MeshInstance3D.new()
	wall.mesh = QuadMesh.new()
	(wall.mesh as QuadMesh).size = Vector2(9, 6)
	wall.position = Vector3(0, 1.5, -1.6)
	var lime := StandardMaterial3D.new()
	lime.albedo_color = Color(0.70, 0.60, 0.47)
	lime.roughness = 1.0
	wall.material_override = lime
	root.add_child(wall)
	var floor := wall.duplicate() as MeshInstance3D
	floor.rotation_degrees.x = -90
	floor.position = Vector3(0, 0, 1.0)
	root.add_child(floor)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	for spec: String in args.slice(3):
		var bits := spec.split(":")
		var state := GLTFState.new()
		var doc := GLTFDocument.new()
		var file := args[0].path_join(bits[0] + ".glb")
		if doc.append_from_file(file, state) != OK:
			printerr("no ", file)
			continue
		var made := doc.generate_scene(state)
		root.add_child(made)
		var who := bits[0].trim_suffix("_sat")
		var skeleton: Skeleton3D = made.find_children("*", "Skeleton3D", true, false)[0]
		var eye := (skeleton.get_bone_global_rest(skeleton.find_bone("eye.L")).origin + skeleton.get_bone_global_rest(skeleton.find_bone("eye.R")).origin) * 0.5
		var player := made.find_children("*", "AnimationPlayer", true, false)
		if not player.is_empty() and (player[0] as AnimationPlayer).has_animation("idle"):
			(player[0] as AnimationPlayer).play("idle")
			(player[0] as AnimationPlayer).seek(1.0, true)
			(player[0] as AnimationPlayer).speed_scale = 0.0
		for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
			if Looks.is_light(part.mesh) or OS.get_environment("LIGHT") != "":
				Looks.dress_light(part, who)
			else:
				Looks.dress(part.mesh, who)
			if part.name in [&"Garment", &"Shoes"]:
				part.visible = false
			for i in part.mesh.get_blend_shape_count():
				var shape := str(part.mesh.get_blend_shape_name(i))
				if bits.size() > 2:
					for one: String in bits[2].split(","):
						if one.get_slice("=", 0) == shape:
							part.set_blend_shape_value(i, float(one.get_slice("=", 1)))
		var from := Vector3(-0.14, 0.0, 0.92)
		var to := Vector3(0, -0.015, 0)
		camera.fov = 23.0
		match bits[1]:
			"three": from = Vector3(-0.60, 0.02, 0.72)
			"profile": from = Vector3(0.90, 0.02, 0.10)
			"top": from = Vector3(-0.25, 0.70, 0.75)
			"bust":
				from = Vector3(-0.25, 0.0, 1.7)
				to = Vector3(0, -0.20, 0)
			"full":
				from = Vector3(0.5, -0.25, 4.4)
				to = Vector3(0, -eye.y * 0.47, 0)
			"collar":
				from = Vector3(-0.45, 0.22, 0.62)
				to = Vector3(0, -0.15, -0.05)
			"collar2":
				from = Vector3(0.62, 0.30, -0.20)
				to = Vector3(0, -0.15, -0.05)
				wall.visible = false
			"nape":
				from = Vector3(-0.45, 0.28, -0.80)
				wall.visible = false
			"back":
				from = Vector3(-1.4, 0.1, -1.4)
				to = Vector3(0, -0.45, 0)
				wall.visible = false
			"child":
				from = Vector3(-0.3, 1.40 - eye.y, 1.7)
				to = Vector3(0, -0.12, 0)
				camera.fov = 50.0
		camera.position = eye + from
		camera.look_at(eye + to)
		for i in 5:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[2].path_join(spec.replace(":", "_").replace("=", "").replace(",", "-") + ".png"))
		wall.visible = true
		made.free()
	print("shots taken")
	quit()
