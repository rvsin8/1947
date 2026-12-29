extends SceneTree
## Somebody gives, speaks, worries and starts to walk, in front of a plain wall: to look at, not to pass.
##   godot --path . --resolution 640x720 --fixed-fps 60 --script res://tests/cast/gestures.gd -- /ABSOLUTE/OUT "Mother/mother" ...

const Cast := preload("res://scripts/cast/cast.gd")
const Person := preload("res://scripts/world/person.gd")

var camera := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var words := OS.get_cmdline_user_args()
	if words.size() < 2:
		print("Say where the pictures go and whom to show.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(words[0])
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.72, 0.64, 0.55)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.80, 0.84, 0.95)
	air.environment.ambient_light_energy = 0.55
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_energy = 1.25
	root.add_child(sun)
	root.add_child(camera)
	camera.fov = 40
	for one: String in words.slice(1):
		await _show(words[0], one.get_slice("/", 0), one.get_slice("/", 1))
	quit()


func _show(folder: String, role: String, asset: String) -> void:
	var p := Person.new(role, asset)
	root.add_child(p)
	p.stand(Vector3.ZERO, 0.0)
	p.be(true)
	if asset == "lampman":
		p.carry("lantern", "Hand", {"lit": false}, Vector3(0, 20, 0))
	var figure := Cast.attach(p)
	var child := Vector3(0.18, 1.40, 1.25)
	p.gaze = child
	camera.look_at_from_position(Vector3(1.15, 1.30, 2.55), Vector3(0, 0.92, 0.1))
	await _frames(70)
	await _take(folder, role, "0-rest")
	figure.bearing.give_hand(child + Vector3(0, -0.50, -0.30), 1.6)
	await _frames(20)
	await _take(folder, role, "1-reaching")
	await _frames(35)
	await _take(folder, role, "2-given")
	await _frames(170)
	p.speak_pose("I do not know what to say to you about all of this, child.", 4.0)
	await _frames(75)
	await _take(folder, role, "3-speaks")
	await _frames(240)
	p.listen("ache", 4.0)
	await _frames(100)
	await _take(folder, role, "4-listens")
	p.walk([Vector3(0, 0, 9)] as Array[Vector3], 1.1)
	await _frames(14)
	camera.look_at_from_position(p.position + Vector3(2.6, 1.2, 0.4), p.position + Vector3(0, 0.9, 0.1))
	await _take(folder, role, "5-sets-out")
	await _frames(50)
	camera.look_at_from_position(p.position + Vector3(2.6, 1.2, 0.4), p.position + Vector3(0, 0.9, 0.1))
	await _take(folder, role, "6-walks")
	p.free()


func _frames(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await process_frame


func _take(folder: String, role: String, title: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("%s-%s.png" % [role.replace(" ", ""), title]))
