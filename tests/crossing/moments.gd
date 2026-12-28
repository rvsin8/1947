extends "res://tests/run_tests.gd"
## Pictures of the game being played, with its people, captions and clock: the real scene, taken to a part of the
## story and left to run. The same marks work on an older tree: copy this file there. Needs a display.
##
##   godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/crossing/moments.gd -- /ABSOLUTE/OUT SUFFIX [moment ...]
##
## LANES=0 leaves the light in the shade as it was. PICTURE=1 takes the second picture setting instead of the finest.
## A software renderer needs more than 8 GB for the station at the finest; take one moment at a time.

const Settings := preload("res://scripts/core/settings.gd")

## [part of the story, seconds it runs, where the child stands, what the child looks at, station wanted]
const MOMENTS := {
	"family": ["radio", 3.0, Vector3(0.75, 0.0, 1.75), Vector3(3.2, 0.95, -0.55), false],
	"sister": ["radio", 4.0, Vector3(1.75, 0.0, 1.45), Vector3(3.0, 0.62, 0.25), false],
	"packing": ["train", 9.0, Vector3(0.75, 0.0, 0.75), Vector3(-0.42, 0.95, -1.75), false],
	"grandfather": ["train", 12.0, Vector3(1.15, 0.0, 0.15), Vector3(2.74, 0.80, -1.31), false],
	"shelter": ["train", 4.0, Vector3(-6.75, -0.10, 1.35), Vector3(-9.0, 0.85, -1.05), false],
	"platform": ["train", 4.0, Vector3(-7.4, 0.78, 47.6), Vector3(-14.5, 1.5, 50.6), true],
}


func _run() -> void:
	await process_frame
	_group = "moments"
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(args[0])
	var wanted: Array = args.slice(2) if args.size() > 2 else MOMENTS.keys()
	for name: String in wanted:
		var m: Array = MOMENTS[name]
		var checks: RefCounted = load(CHECKS).new(self)
		await checks.start_game()
		Settings.picture = int(OS.get_environment("PICTURE"))
		Settings.picture_chosen = true
		Settings.apply(root)
		await checks.jump(m[0])
		var game: Node = checks.main
		var robot: RefCounted = checks.robot
		await robot.until(func() -> bool: return game.player.can_move, 120.0, "control")
		if m[4]:
			await robot.until(func() -> bool: return game.story.morning.station != null and not game.story.morning.station.building, 90.0, "the station")
		var way: Vector3 = m[3] - (m[2] + Vector3(0, 1.40, 0))
		game.player.place(m[2], rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())))
		if OS.get_environment("LANES") == "0" and game.stage.season.get("lanes") != null:
			game.stage.season.lanes.force = 0.0
			game.stage.season._show()
		await robot.rest(m[1])
		if OS.get_environment("WHO") != "":
			for role: String in game.story.people:
				var p: Node3D = game.story.people[role]
				print("  %-14s at (%.2f, %.2f, %.2f) %s" % [role, p.global_position.x, p.global_position.y, p.global_position.z, "" if p.visible else "hidden"])
		if DisplayServer.get_name() != "headless":
			RenderingServer.render_loop_enabled = true
			var share := root.scaling_3d_scale
			root.scaling_3d_scale = 0.12
			for i in 8:
				await RenderingServer.frame_post_draw
			root.scaling_3d_scale = share
			for i in 2:
				await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			picture.save_png(args[0].path_join("%s_%s.png" % [name, args[1]]))
			var lost := _black_squares(picture)
			check(lost.is_empty(), "%s: no black squares" % name + ("" if lost.is_empty() else ", first at %s" % lost[0]))
			RenderingServer.render_loop_enabled = false
			print("MEMORY %s | engine %.0f MB, most %.0f MB | textures %.0f MB, buffers %.0f MB, video %.0f MB | pipelines made: surface %d draw %d special %d" % [name, OS.get_static_memory_usage() / 1048576.0, OS.get_static_memory_peak_usage() / 1048576.0,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)])
		print("MOMENT ", name)
		await checks.end_game()
		complaints.take()
	_report()


## Eight points square and wholly black. Nothing in this world is: it is how a number that is none looks once it
## has been through a blur.
func _black_squares(picture: Image) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	picture.convert(Image.FORMAT_RGB8)
	var bytes := picture.get_data()
	var wide := picture.get_width()
	for y in range(0, picture.get_height() - 8, 4):
		for x in range(0, wide - 8, 4):
			var black := true
			for i in 64:
				var k := 3 * ((y + i / 8) * wide + x + i % 8)
				if bytes[k] > 2 or bytes[k + 1] > 2 or bytes[k + 2] > 2:
					black = false
					break
			if black:
				found.append(Vector2i(x, y))
	return found
