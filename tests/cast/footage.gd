extends SceneTree
## The same moments of the story from the same place at the child's own height, with the figures the game has now and
## with the new ones. The game makes every moment; only the child is put on a mark. No light or lens is set here.
##
##   CAST=0 godot --path . --resolution 960x540 --fixed-fps 60 --disable-render-loop --script res://tests/cast/footage.gd -- /ABS/OUT [clip ...]
##   CAST=1 godot ... the same
##
## Writes twelve pictures for each second. The story's own speech runs on underneath, with the captions hidden.

const Checks := preload("res://tests/checks.gd")
const Company := preload("res://scripts/cast/company.gd")
const Settings := preload("res://scripts/core/settings.gd")

## Part of the story, where the child stands, what it looks at, seconds, and who is asked for a movement at which second.
const CLIPS := {
	"radio": ["radio", Vector3(1.15, 0.0, 1.35), Vector3(3.05, 0.92, -0.20), 8.0, []],
	"radio_near": ["radio", Vector3(2.05, 0.0, 0.10), Vector3(2.80, 0.98, -1.25), 7.0, []],
	"packing": ["bundle", Vector3(-1.95, 0.0, -0.45), Vector3(-0.86, 1.12, -1.95), 17.0, [["mother", &"fold", 0.4]]],
	"station": ["train", Vector3(-0.80, 0.0, -0.10), Vector3(0.16, 0.90, -1.18), 8.0, [["sister", &"glance", 0.5]]],
	"night": ["august", Vector3(0.75, 0.0, 2.25), Vector3(-0.92, 1.18, 1.95), 9.0, [["grandfather", &"shawl", 0.5]]],
	"night_old": ["august", Vector3(0.10, 0.0, 0.62), Vector3(-1.05, 1.15, -0.62), 9.0, [["grandfather", &"shawl", 0.5]]],
}

var test: Checks
var passed := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, words: String) -> bool:
	if not ok:
		print("FAIL ", words)
	return ok


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var with_cast := OS.get_environment("CAST") == "1"
	var company: Company = null
	if with_cast:
		company = Company.new()
		root.add_child(company)
	test = Checks.new(self)
	print("RUN ", RenderingServer.get_current_rendering_method(), " | ", RenderingServer.get_video_adapter_name(), " | ", root.size, " | cast ", with_cast)
	for clip: String in CLIPS:
		if args.size() > 1 and not clip in args.slice(1):
			continue
		var c: Array = CLIPS[clip]
		await test.start_game()
		await test.jump(c[0])
		test.main.frame_watch.set_process(false)
		Settings.picture = int(OS.get_environment("CAST_PICTURE")) if OS.has_environment("CAST_PICTURE") else 1
		Settings.picture_chosen = true
		Settings.apply(root)
		await test.robot.until(func() -> bool: return test.main.player.can_move, 90.0, "the child can move")
		test.main.player.place(c[1], 0.0)
		await test.robot.rest(0.5)
		test.robot.face(c[2])
		await test.robot.rest(0.4)
		var folder := out.path_join("%s_%s" % [clip, "after" if with_cast else "before"])
		DirAccess.make_dir_recursive_absolute(folder)
		test.main.hud.visible = false
		var took := 0.0
		# The first pictures only let the light settle.
		for i in 6:
			RenderingServer.force_draw(false, 1.0 / 12.0)
		var asked := {}
		for i in int(float(c[3]) * 12.0):
			for wish: Array in c[4]:
				if company != null and i / 12.0 >= wish[2] and not asked.has(wish[0]):
					for figure in company.figures:
						if figure.who == wish[0] and figure.person == test.main.story.person(wish[0]):
							asked[wish[0]] = figure.performing() == wish[1] or figure.perform(wish[1], Company.STATION if wish[1] == &"glance" else null)
			var began := Time.get_ticks_usec()
			RenderingServer.force_draw(false, 1.0 / 12.0)
			took += (Time.get_ticks_usec() - began) / 1000.0
			root.get_texture().get_image().save_jpg(folder.path_join("%04d.jpg" % i), 0.93)
			for k in 5:
				await physics_frame
			test.main.hud.visible = false
		print("CLIP %s | %d pictures | mean %.0f ms to draw | draws %d | primitives %d" % [clip, int(float(c[3]) * 12.0), took / (float(c[3]) * 12.0),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		await test.end_game()
	quit()
