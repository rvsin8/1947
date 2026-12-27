extends SceneTree
## Render a side view with --resolution 560x300 --disable-render-loop --fixed-fps 24.
## Check the real mesh, shader and instance parameters against fixed floor marks.

const Person := preload("res://scripts/world/person.gd")
const SPEED := 0.82
const STEP := 1.0 / 24.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("The cane check needs a renderer.")
		quit(2)
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.95
	camera.position = Vector3(-3, 0.875, 0)
	camera.look_at(Vector3(0, 0.875, 0))
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color.WHITE
	camera.environment = sky
	var elder := Person.new("grandfather", "elder_up")
	root.add_child(elder)
	elder.be(true)
	elder.position.z = -1.71
	var route: Array[Vector3] = [Vector3(0, 0, 3)]
	await process_frame
	var planted := Vector3.ZERO
	var failed := false
	for frame in range(-12, 41):
		elder.go_along(route, SPEED * STEP, STEP)
		await process_frame
		if not (frame in range(21, 31) or frame == 39):
			continue
		var feet := elder.performance.feet(elder._stride)
		var tip := elder.position + Vector3(-0.154, 0.76 * feet.y, 0.4675 + feet.x)
		if frame == 21:
			planted = tip
		if frame != 39 and (tip.distance_to(planted) > 0.001 or tip.y > 0.001):
			failed = true
		RenderingServer.force_draw()
		var picture := root.get_texture().get_image()
		var scale := Vector2(picture.get_size()) / root.get_visible_rect().size
		var here := camera.unproject_position(tip + Vector3.UP * 0.006) * scale
		if not _ink(picture, here):
			printerr("Missing tip at frame ", frame, " near ", here)
			failed = true
		if frame == 39:
			var floor_mark := camera.unproject_position(Vector3(tip.x, 0.004, tip.z)) * scale
			if tip.y < 0.03 or _ink(picture, floor_mark):
				printerr("Cane did not clear the floor.")
				failed = true
	print("Cane support and lift: ", "failed" if failed else "passed")
	quit(1 if failed else 0)


func _ink(picture: Image, at: Vector2) -> bool:
	var pixel := Vector2i(at.round())
	for x in range(pixel.x - 1, pixel.x + 2):
		if picture.get_pixel(x, pixel.y).r < 0.7:
			return true
	return false
