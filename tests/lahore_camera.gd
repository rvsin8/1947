extends SceneTree
## Accelerated route inspection. Run with --fixed-fps 12 and an output prefix after --.
const Review := preload("res://scripts/world/landmarks/review.gd")
# Frame, local north, local east, eye level, yaw and pitch.
const KEYS := [
	[0, 154, 340, -2.34, 0, 13],
	[12, 154, 330, -2.34, 0, 7],
	[15, 154, 324.24, -2.34, 0, 10],
	[16, 156.7, 324.24, -2.34, 40, 12],
	[18, 156.7, 318.24, -2.34, 5, 8],
	[19, 154, 318.24, -2.34, 0, 4],
	[22, 154, 311, -2.34, 0, 3],
	[31, 154, 311, -2.34, 90, 4],
	[53, 10, 311, -2.34, 90, 3],
	[61, 0, 311, -2.34, 0, 6],
	[76, 0, 276, -2.34, 0, 5],
	[92, 0, 201, -2.34, 0, 12],
	[100, 0, 179.4, -2.34, 0, 19],
	[109, 0, 170.6, 1.4, 0, 5],
	[119, 0, 140, 1.4, 0, 6]
]


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var review := Review.new()
	root.add_child(review)
	review.child.process_mode = Node.PROCESS_MODE_DISABLED
	review.set_physics_process(false)
	review.caption.hide()
	review.subtitle.hide()
	var camera := review.child.camera
	var prefix := OS.get_cmdline_user_args()[0]
	var k := 0
	for i in 120:
		if i > KEYS[k + 1][0]:
			k += 1
		var a: Array = KEYS[k]
		var b: Array = KEYS[k + 1]
		var t: float = float(i - a[0]) / (b[0] - a[0])
		var pos := Vector3(a[1], a[3], a[2]).lerp(Vector3(b[1], b[3], b[2]), t)
		if i >= 61 and i <= 76:
			pos.y += 0.9 * clampf((9.3 - absf(pos.z - 294.47)) / 1.5, 0, 1)
		camera.global_position = pos
		camera.rotation_degrees = Vector3(
			lerpf(a[5], b[5], t), lerpf(a[4], b[4], smoothstep(0, 1, t)), 0
		)
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("%s%03d.png" % [prefix, i]) != OK:
			quit(1)
			return
	quit()
