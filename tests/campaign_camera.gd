extends "res://tests/run_tests.gd"
## Sample the actual robot playthrough. Never change placement, lighting, captions or input.
## CAPTURE_DIR=/abs/dir godot --fixed-fps 60 --script res://tests/campaign_camera.gd -- july
## Optional CLIP_BEAT=radio CLIP_FIRST=15 CLIP_COUNT=180 captures at 15 fps of game time.
## Optional PICTURE=0 takes the finest picture, which a software renderer would not choose by itself.
const Story := preload("res://scripts/story/story.gd")
const Settings := preload("res://scripts/core/settings.gd")
var folder := OS.get_environment("CAPTURE_DIR")
var clip := OS.get_environment("CLIP_BEAT")
var first := int(OS.get_environment("CLIP_FIRST"))
var frames := int(OS.get_environment("CLIP_COUNT"))
var subject: Story
var stamp := 0
var recorded := 0
var index := 0
var observed := ""
var captured := {}


func _initialize() -> void:
	if DisplayServer.get_name() == "headless" or not folder.is_absolute_path() or DirAccess.make_dir_recursive_absolute(folder) != OK:
		printerr("Use a display and set CAPTURE_DIR to an absolute directory.")
		quit(2)
		return
	RenderingServer.render_loop_enabled = false
	node_added.connect(_look)
	super()


func _look(node: Node) -> void:
	if node is Story:
		if OS.get_environment("PICTURE") != "":
			Settings.picture = clampi(int(OS.get_environment("PICTURE")), 0, Settings.LIGHTEST)
			Settings.picture_chosen = true
			Settings.apply(root)
		node.beat_began.connect(_enter.bind(node))


func _enter(part: String, story: Story) -> void:
	subject = story
	observed = part
	stamp = _steps
	index = Story.Text.PARTS.keys().find(part) + 1
	print("CHAPTER ", index, " ", part, " at physics tick ", stamp)


func _watch() -> void:
	super()
	if not is_instance_valid(subject) or not subject.is_inside_tree():
		return
	var age := _steps - stamp
	var key := "%02d-%s" % [index, observed]
	var movie := observed == clip and age >= first and (age - first) % 4 == 0 and recorded < frames
	var still := age in [258, 643, 1440] or (age == 75 and observed == "after")
	if observed == "train" and age in [5100, 9900, 14400, 18600, 23100]:
		still = true
	if observed in ["passage","crossing"] and age in [3400, 6100, 9000, 12100, 16600]:
		still = true
	if not movie and not still:
		return
	var start := Time.get_ticks_usec()
	RenderingServer.force_draw(false)
	var pixels := root.get_texture().get_image()
	if pixels == null:
		check(false, "empty capture at " + key)
		return
	if still:
		check(pixels.save_png(folder.path_join("%s-%05d.png" % [key, age])) == OK, "write " + key)
		captured[observed] = true
	if movie:
		check(pixels.save_png(folder.path_join("frame-%04d.png" % recorded)) == OK, "write gameplay")
		recorded += 1
	print("FRAME ", key, " ", age, " ", int((Time.get_ticks_usec() - start)/1000), "ms including readback and PNG, draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " static peak MiB ", int(OS.get_static_memory_peak_usage()/1048576))


func _report() -> void:
	print("Recorded ", recorded, " frames and sampled ", captured.keys())
	if frames > 0:
		check(recorded == frames, "requested gameplay length")
	if _group == "july":
		check(captured.size() == Story.Text.PARTS.size(), "every story section sampled")
	super()
