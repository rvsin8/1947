extends "res://tools/stills.gd"
## Frame presentation cost, including shadow passes. Run alone in a real
## window with --fixed-fps 30 for a repeatable scene. Timings use real
## monotonic time, never the game clock or the artificial timestep.
var count := 8
var levels := ["auto","low","unshadowed"]
var places := ["home","lane","station"]
var tag := ""
var initial := 0
var frame := 0

func _run() -> void:
	Save.path = "user://measure-%d.json" % OS.get_process_id()
	Settings.path = "user://measure-%d.cfg" % OS.get_process_id()
	if OS.has_environment("CROSSING_COUNT"):
		count = maxi(2,int(OS.get_environment("CROSSING_COUNT")))
	if OS.has_environment("CROSSING_LEVELS"):
		levels.assign(OS.get_environment("CROSSING_LEVELS").split(","))
	if OS.has_environment("CROSSING_PLACES"):
		places.assign(OS.get_environment("CROSSING_PLACES").split(","))
	if OS.has_environment("CROSSING_VIEWS"):
		folder = OS.get_environment("CROSSING_VIEWS")
	DirAccess.make_dir_recursive_absolute(folder)
	print("RUN ",RenderingServer.get_video_adapter_name(), " ",RenderingServer.get_current_rendering_method()," ",root.size, "  samples=",count)
	var begin := Time.get_ticks_msec()
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	print("MENU ready ",Time.get_ticks_msec()-begin)
	while not game.world_ready:
		await process_frame
	print("WORLD ready ",Time.get_ticks_msec()-begin)
	initial = Settings.picture
	game._close_cover()
	game._play("radio")
	game.frame_watch.set_process(false)
	game.hud.lids.closure = 0.0
	for who: String in ["sister","father"]:
		game.story.person(who)._process(1.4)
	await process_frame
	print("FIRST game frame ",Time.get_ticks_msec()-begin)
	camera = game.player.camera
	for place: String in places:
		match place:
			"home":
				game.player.place(Vector3(1.0,0,1.8),-54.5,-11.0)
			"lane":
				game.jump_to("errand_out")
				game.player.place(Vector3(-6.5,-0.1,5.2),0.0,1.5)
			"station":
				game.jump_to("train")
				root.disable_3d = true
				while game.story.morning.train == null:
					await process_frame
				game.story.morning.clock.set_to(498.0)
				game.story.morning.train.stand_at(498.0)
				game.player.place(Vector3(-23,0.75,48),-105.0,4.0)
		game.frame_watch.set_process(false)
		game.hud.lids.closure = 0.0
		root.disable_3d = false
		for level: String in levels:
			Settings.picture = initial if level == "auto" else (0 if level == "fine" else 2)
			Settings.extra = 0 if level != "minimum" else 3
			Settings.apply(root)
			if level == "unshadowed":
				for light: Light3D in get_nodes_in_group(Settings.SHADOWS):
					light.shadow_enabled = false
			var dress: Node = game.stage.find_child("Detail",true,false)
			if is_instance_valid(dress) and "_wait" in dress:
				dress._wait = 0.0
				dress._process(0.3)
			tag = place + "-" + level
			await _measure()
			if OS.has_environment("CROSSING_GROUPS") and level == levels.front():
				_groups()
			if OS.has_environment("CROSSING_INVENTORY") and level == levels.front():
				_inventory()
	game.queue_free()
	await process_frame
	await process_frame
	Save.erase()
	quit()


func _measure() -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var frames: Array[float] = []
	var start := Time.get_ticks_usec()
	var last := start
	for i in count:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
	var fps := 1000000.0 * count / (last - start)
	frames.sort()
	var record := {"place":tag,"picture":Settings.picture,"scale":root.scaling_3d_scale,
			"fps":snappedf(fps,0.01),"p50ms":frames[count / 2],"p95ms":frames[ceili(count * 0.95) - 1],
			"vis":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			"shadow":root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			"calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	print("FRAME ",JSON.stringify(record))
	print("SAVE ",root.get_texture().get_image().save_png(folder.path_join(tag + ".png")))


func _inventory() -> void:
	var items := []
	for node: GeometryInstance3D in game.find_children("*", "GeometryInstance3D", true, false):
		if not node.is_visible_in_tree():
			continue
		var mesh: Mesh
		var instances := 1
		if node is MeshInstance3D:
			mesh = node.mesh
		elif node is MultiMeshInstance3D and node.multimesh:
			mesh = node.multimesh.mesh
			instances = node.multimesh.visible_instance_count
			if instances < 0:
				instances = node.multimesh.instance_count
		if not mesh is ArrayMesh:
			continue
		var cost := 0
		for i in mesh.get_surface_count():
			cost += (mesh as ArrayMesh).surface_get_array_index_len(i) / 3
		var box: AABB = node.global_transform * node.get_aabb()
		var gap := camera.global_position.distance_to(camera.global_position.clamp(box.position,box.end))
		items.append([cost * instances, str(node.get_path()), roundi(gap), node.cast_shadow, roundi(box.size.length())])
	items.sort_custom(func(a: Array,b: Array) -> bool: return a[0] > b[0])
	for it: Array in items.slice(0,32):
		print("COST ", it)



# One warm frame per omission, without moving the camera or advancing
# any clock. Compare primitives, not timings, in this diagnostic.
func _groups() -> void:
	var group := {}
	for node: GeometryInstance3D in game.find_children("*","GeometryInstance3D",true,false):
		if not node.is_visible_in_tree():
			continue
		var path := str(node.get_path()).trim_prefix("/root/Main/")
		var bits := path.split("/")
		var key: String = bits[1]
		if path.begins_with("Stage/Detail/"):
			key = "Court" if bits[2]=="Courtyard" else "Details"
		elif path.contains("Station/Train/"):
			key = "Train"
		elif path.begins_with("Stage/Station/") and node is MultiMeshInstance3D:
			key = "Passengers"
		elif path.begins_with("Stage/Joined") or path.begins_with("Stage/@"):
			key = "Combined"
		elif key in ["Mother","Father","Littlesister","Grandfather","Neighbour","Carter","Shopkeeper","Lampman","Manwiththenewspaper"]:
			key = "People"
		elif not key in ["Station","Lane","July","August","Town","Animals","Courtyard"]:
			key = "Other"
		if not group.has(key):
			group[key] = []
		group[key].append(node)
	var vis := _prim(false)
	var shadow := _prim(true)
	for key: String in group:
		for node: GeometryInstance3D in group[key]:
			node.visible = false
		RenderingServer.force_draw(false)
		print("GROUP ",tag," ",key," ",group[key].size(),"  visible ",vis-_prim(false)," shadows ",shadow-_prim(true))
		for node: GeometryInstance3D in group[key]:
			node.visible = true


func _prim(shadow: bool) -> int:
	return root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW if shadow else Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
