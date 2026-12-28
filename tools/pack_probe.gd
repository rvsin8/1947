extends SceneTree
## Run with the Godot editor binary, passing an exported executable via
## --main-pack. This checks the resources in the pack, outside the repo.
var checked := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func expect(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failures += 1
		printerr("MISSING  ",label)


func _run() -> void:
	var first := str(ProjectSettings.get_setting("application/run/main_scene"))
	print("Packed entry is ",first)
	var scene := load(first) as PackedScene
	expect(scene!=null,"main scene")
	for excluded in ["archive","tools","tests"]:
		expect(not DirAccess.dir_exists_absolute("res://"+excluded),"excluded folder "+excluded)
	for present in ["assets/cover/knot.png","assets/cover/mark.svg","assets/fonts/NotoSansGurmukhi.ttf","assets/fonts/NotoNaskhArabic.ttf","scripts/story/passage.gd","scripts/ui/story_notes.gd","scripts/ui/story_prints.gd","scripts/ui/recent_lines.gd","scripts/language/punjabi.gd","scripts/world/east.gd","scripts/world/country.gd","shaders/paddy.gdshader","assets/meshes/girl_up.glb"]:
		expect(ResourceLoader.exists("res://"+present),present)
	if scene==null:
		quit(1)
		return
	var game := scene.instantiate()
	root.add_child(game)
	for i in 120:
		await process_frame
	expect(game.cover!=null,"live cover")
	for press in [true,false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.pressed = press
		Input.parse_input_event(e)
		await process_frame
	for i in 115:
		await process_frame
	expect(game.intro!=null and game.at==1,"game begins from the cover")
	for press in [true,false]:
		var e := InputEventKey.new()
		e.keycode = KEY_SPACE
		e.pressed = press
		Input.parse_input_event(e)
		await process_frame
	for i in 460:
		await process_frame
	expect(game.at==2 and game.story.beat=="radio","arrived in the courtyard")
	print("Courtyard goal    ", game.hud.aim_text)
	print(checked," release checks, ",failures," failures")
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	quit(int(failures>0))
