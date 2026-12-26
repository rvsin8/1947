extends "res://tools/stills.gd"
const Country := preload("res://scripts/world/country.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Road := preload("res://scripts/story/passage_time.gd")

func _run() -> void:
	Save.path = "user://country-test.json"
	Settings.path = "user://country-test.cfg"
	DirAccess.make_dir_recursive_absolute(folder)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	while not game.world_ready:
		await process_frame
	root.disable_3d = true
	game._close_cover()
	game.intro.queue_free()
	game.intro = null
	await process_frame
	camera = Camera3D.new()
	root.add_child(camera)
	camera.far = 174
	camera.make_current()
	game.stage.season.change("morning")
	var land := Country.new()
	game.story.add_child(land)
	var start := Time.get_ticks_msec()
	land.construct(false,false)
	print("Road built in ",Time.get_ticks_msec()-start," ms")
	land.move(73.0,0.0,Vector3(193,1,46))
	root.disable_3d = false
	await view("path",Vector3(50,1.39,-16),Vector3(76,2,-4))
	await view("wheel",Vector3(115,1.39,21.3),Vector3(122,1,17))
	await view("fields",Vector3(157,1.42,41.2),Vector3(185,2.1,45))
	await view("cart",Vector3(186,1.41,43),Vector3(194,1.1,48.9))
	await view("woman",Vector3(193.66,1.4,45.36),Vector3(194.5,1.39,47.1))
	game.stage.season.change("forenoon")
	await view("canal",Vector3(229,1.39,41.5),Vector3(238,1.78,37))
	await view("water",Vector3(236.5,1.4,38.2),Vector3(238,0.56,34))
	await view("orchard",Vector3(289,1.36,26.78),Vector3(293.1,0.72,22))
	await view("brick",Vector3(351.6,1.39,40.34),Vector3(358,1.24,39.9))
	var train := Train.new()
	game.story.add_child(train)
	train.build()
	train.travel(Vector2(Road.STOP,0),0)
	land.woman.stand(Vector3(194.0,0.39,52.08),0)
	await view("in_car",Vector3(186.5,2.4,53.9),Vector3(195.2,2.12,54.04))
	await view("bowls",Vector3(188.1,2.24,53.7),Vector3(189.95,3.05,55.56))
	await view("doorway",Vector3(194,2.4,53.65),Vector3(194,1.69,52.1))
	await view("railroad",Vector3(226,4.21,34),Vector3(196,1.6,53))
	game.queue_free()
	await process_frame
	Save.erase()
	quit()
