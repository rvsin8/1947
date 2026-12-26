extends "res://tools/stills.gd"
const East := preload("res://scripts/world/east.gd")
const Journey := preload("res://scripts/story/journey.gd")

func _run() -> void:
	Save.path = "user://east-test.json"
	Settings.path = "user://east-test.cfg"
	DirAccess.make_dir_recursive_absolute(folder)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	while not game.world_ready:
		await process_frame
	root.disable_3d = true
	game._close_cover()
	game.intro.queue_free()
	game.intro=null
	await process_frame
	camera = Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	game.stage.season.change("evening")
	var j := Journey.new()
	j.route = "five"
	j.board = "full"
	j.step = "door"
	var east := East.new()
	game.story.add_child(east)
	east.build(true)
	east.reflect(j,true)
	root.disable_3d = false
	await view("sidings",Vector3(4,1.32,4),Vector3(-9,1.75,8))
	await view("east",Vector3(0,1.32,10),Vector3(0,1.45,-3))
	await view("names",Vector3(-0.5,1.32,4.36),Vector3(0,1.42,1.2))
	await view("indigo",Vector3(-3.5,1.32,5),Vector3(-4,1.21,-1))
	await view("pump",Vector3(4.5,1.32,1.3),Vector3(6.0,1.12,-1.02))
	await view("arches",Vector3(-3,1.32,-1),Vector3(0,1.8,-8))
	await view("quilts",Vector3(0,1.32,-8.45),Vector3(2,2.3,-20))
	await view("aunt",Vector3(-6,1.32,-16.4),Vector3(5,2.1,-21))
	await view("tree",Vector3(4,1.32,-16.52),Vector3(6,2.1,-22))
	game.stage.season.change("sunday")
	await view("teashop",Vector3(6,1.32,-23.1),Vector3(6,1.42,-28.5))
	game.queue_free()
	await process_frame
	Save.erase()
	quit()

func view(id: String, at: Vector3, target: Vector3) -> void:
	await super.view(id,at+East.ORIGIN,target+East.ORIGIN)

