extends "res://tools/stills.gd"
## First-person inspection of tea service using the in-game objects.
const Tea := preload("res://scripts/story/tea.gd")

func _run() -> void:
	Save.path = "user://tea-test.json"
	Settings.path = "user://tea-test.cfg"
	DirAccess.make_dir_recursive_absolute(folder)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	while not game.world_ready:
		await process_frame
	game._close_cover()
	game._play("radio")
	game.frame_watch.set_process(false)
	game.hud.lids.closure = 0.0
	var s: Node = game.story
	var tea: Tea
	while tea == null or tea.cups.is_empty():
		await process_frame
		for child in s.get_children():
			if child is Tea:
				tea = child
	for who: String in ["grandfather","mother","father","sister"]:
		s.person(who)._process(1.3)
	camera = s.player.camera
	root.disable_3d = false
	s.player.place(Vector3(1.0,0,1.8),-54.5,-11.0)
	await shot("shopkeeper")
	game.hud.visible = false
	s.player.place(Vector3(2.44,0,-0.32),-49.5,3.6)
	s.person("mother").gaze = s.player
	s.person("mother")._process(1.1)
	var cup := tea.cups[2]
	tea._hand = Tea.Offer.new()
	tea.add_child(tea._hand)
	tea._active = true
	tea._held(cup, true)
	cup.reparent(tea._hand, false)
	cup.transform = Transform3D.IDENTITY
	tea._up = 1.0
	await shot("raised")
	tea._out = 0.45
	await shot("extended")
	tea._out = 0.0
	s.player.place(Vector3(1.6,0,0.40),-76.0,-34.0)
	await shot("stall")
	s.player.place(Vector3(2.48,0,-0.38),-7.5,-26.0)
	await shot("cups")
	tea._active = false
	s.player.place(Vector3(2.44,0,-0.32),-49.5,3.6)
	tea._hand.fill()
	tea._hand.carry(camera,0.0,0.0,0.0,1.0 / 60.0)
	await shot("water")
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.15).timeout
	quit()
