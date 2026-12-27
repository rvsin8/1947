extends "res://tests/run_tests.gd"
## Fast isolated checks. These are simulated minutes, with no story or player.
## check.gd exercises the same station from the cover with the game running.
const Settings := preload("res://scripts/core/settings.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")

var station: Station


func _run() -> void:
	await process_frame
	_group = "rail"
	var stage := Node3D.new()
	var town := Node3D.new()
	town.name = "Town"
	stage.add_child(town)
	root.add_child(stage)
	station = Station.new()
	await station.build(stage)
	_board()
	_track()
	_passengers()
	station.clear()
	await process_frame
	check(not is_instance_valid(station), "the station has gone")
	stage.queue_free()
	await process_frame
	for words in complaints.take():
		check(false, "engine: " + words)
	_report()


func _board() -> void:
	var board := station.get_node_or_null("Chalk") as MeshInstance3D
	if not check(board != null, "a single surface holds the timetable"):
		return
	check(board.position.distance_to(Station.BOARD) < 0.03, "the writing stays against the slate")
	var ink := (board.mesh as QuadMesh).material as ShaderMaterial
	if not check(ink != null, "chalk and rub share a material"):
		return
	var writing := ink.get_shader_parameter("writing") as Texture2D
	if not check(writing != null, "one sheet of hand lettering"):
		return
	# Red is fresh chalk, green what the sleeve left of the former time.
	var marks := writing.get_image()
	if not check(marks != null and marks.has_mipmaps(), "the marks have mipmaps for the view from the street"):
		return
	var fresh := 0
	var old := 0
	for y in range(0, marks.get_height(), 4):
		for x in range(0, marks.get_width(), 4):
			var p := marks.get_pixel(x, y)
			if p.r > 0.9 and x > marks.get_width() * 0.6:
				fresh += 1
			if p.g > 0.5 and y > marks.get_height() * 0.34:
				old += 1
	check(old > 0 and fresh > old, "the former time survives underneath the fresh chalk")
	# The drawing names each line it holds. The former time is wiped, not written again.
	var drawing := FileAccess.get_file_as_string("res://scripts/world/rail/timetable.svg")
	check(drawing.count('<g stroke="red"') == 2, "one fresh place and one fresh time")
	check(drawing.count('stroke="lime"') == 1, "one time was wiped")


func _track() -> void:
	same(station._hands.size(), 3, "road clock and both faces on the platform")
	same(station._doorway.size(), 2, "two gaps in the edge")
	for side in 2:
		var step := Train.door(Train.OURS, side)
		var edge: StaticBody3D = station._doorway[side]
		near(edge.position.x, step.x, 0.001, "the open edge meets the step")
		near(edge.position.z, Station.EDGE - 0.02, 0.001, "the barrier runs along the platform")
	_minute(487.5, -2.88, false)
	_minute(488.0, 0.0, true)
	_minute(514.99, 0.0, true)
	near(station.signal_arm.rotation_degrees.z, 0.0, 0.001, "line held before the bell")
	# A late Continue has not received any old minute signals.
	_minute(518.42, 0.0, true)
	near(station.signal_arm.rotation_degrees.z, -42.0, 0.001, "signal cleared on a late Continue")
	_minute(519.99, 0.0, true)
	_minute(520.0 + 1.5 / 8.0, 0.30375, false)
	_minute(520.0 + 3.7 / 8.0, 1.84815, false)
	_minute(520.0 + 6.0 / 8.0, 4.86, false)
	_minute(520.0 + 18.0 / 8.0, 43.74, false)
	_minute(520.0 + 22.0 / 8.0, 65.34, false)


func _minute(minute: float, metres: float, open: bool) -> void:
	var train := station.train
	train.stand_at(minute)
	station.open_doorway(train.standing)
	station.show_time(minute)
	var at := " at %.3f" % minute
	near(train.gone, metres, 0.001, "displacement" + at)
	same(train.standing, open, "standing" + at)
	for edge: StaticBody3D in station._doorway:
		same(edge.collision_layer == 0, open, "platform edge" + at)
	check(not train._floor.is_empty() and train._floor.all(func(body: StaticBody3D) -> bool:
		return (body.collision_layer != 0) == open), "coach floor" + at)
	var hour := Basis(Vector3.BACK, -TAU * floorf(minute) / 720.0)
	var hand := Basis(Vector3.BACK, -TAU * fposmod(floorf(minute), 60.0) / 60.0)
	for pair: Array in station._hands:
		check(pair[0].basis.is_equal_approx(hour) and pair[1].basis.is_equal_approx(hand), "both hands" + at)


func _passengers() -> void:
	station.train.stand_at(510.0)
	station.open_doorway(true)
	station.move_people(510.0, func(_p: Vector3) -> bool: return true)
	check(station._in.is_empty(), "nobody vanishes while watched")
	station.move_people(510.0, func(_p: Vector3) -> bool: return false)
	station.move_people(510.0, func(_p: Vector3) -> bool: return false)
	same(station._in.size(), Station.BOARDING.size(), "each traveller got in once")
	same(station.aboard.get_parent(), station.train, "the crowd rides in the moving train")
	for i in Station.BOARDING.size():
		var n: int = Station.BOARDING[i][0]
		check(Crowd.is_here(station.aboard, i) and not Crowd.is_here(station.waiting, n), "one place for traveller %s" % n)
	check(Crowd.is_here(station.waiting, Station.PORTER), "the porter is still on the platform")
	for group: Node3D in [station.waiting, station.aboard]:
		var parts := group.find_children("*", "MultiMeshInstance3D", false, false)
		check(not parts.is_empty() and parts.all(func(part: MultiMeshInstance3D) -> bool:
			return part.multimesh.use_custom_data and part.multimesh.use_colors == Settings.on_opengl()), "batched colour and dye on " + group.name)
