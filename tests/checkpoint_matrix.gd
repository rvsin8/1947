extends "res://tests/run_tests.gd"
## Save contracts are distinct from the real-key campaign walks. Exercise the
## cross product of arrivals, slate entries, arch choices and private answers
## without calling those states independent playthroughs.
const Journey := preload("res://scripts/story/journey.gd")
const Story := preload("res://scripts/story/story.gd")
const Save := preload("res://scripts/core/save_game.gd")
const Aftermath := preload("res://scripts/story/aftermath.gd")
const Cases := preload("res://tests/checks.gd")


func _run() -> void:
	await process_frame
	var game := Cases.new(self)
	_group = "journey_matrix"
	var count := 0
	for route: String in Journey.RAIL + Story.Text.ENDINGS.keys():
		for board: String in Journey.BOARD:
			for arch: String in Journey.ARCH:
				for entry: String in Journey.BOOK:
					_round_trip(route, board, arch, entry)
					count += 1
	print("JOURNEY_CASES ", count)
	_group = "yard_recovery"
	await _yard(game)
	await game.end_game()
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	_report()


func _round_trip(route: String, board: String, arch: String, entry: String) -> void:
	var j := Journey.new()
	j.route = route
	j.board = board
	j.first_board = board
	j.step = "pass"
	j.advance(Journey.COPY_AT)
	j.record_claim(arch)
	j.step = "done"
	j.entry = entry
	j.answer = "two"
	j.board = "blank"
	var saved := Journey.new()
	var label := "/".join([route, board, arch, entry])
	if not check(saved.from_save(JSON.parse_string(JSON.stringify(j.to_save()))), label + " loads"):
		return
	check([saved.route, saved.step, saved.answer, saved.entry, saved.claim, saved.copied, saved.board]
		== [route, "done", "two", entry, arch, board, "blank"], label + " keeps the two records separate")
	check(saved.by_rail() == (route in ["five","four","alone","with_him"])
		and saved.overheard == (board == "full" and arch in ["hindu","muslim"])
		and saved.public_question == (arch != "back"), label + " preserves who heard what")
	check(Aftermath.east(saved) == Aftermath.east(j), label + " restores the same last page")


func _yard(game: Cases) -> void:
	# A perfectly readable but stale station position would put Kiran outside
	# the locked October door. Keep her answers and recover only the position.
	for step: String in ["watch", "tap", "book", "leave", "done"]:
		var j := Journey.new()
		check(j.from_save({"route":"alone","step":step,"position":[0,9.9,0,0]})
			and j.step == step and j.position.is_empty(), step + " drops a stale platform position")
		var good := [5.84,-26.94,51.0,-12.0]
		check(j.from_save({"route":"alone","step":step,"position":good})
			and j.position == good, step + " keeps a valid position inside")
	var lane := Journey.new()
	check(lane.from_save({"route":"alone","step":"watch","watch":{"seconds":45},
		"position":[0,-12,0,0]}) and not lane.position.is_empty(), "the lane stays accessible once Masi lets them in")
	var kept := game.arrival("four")
	kept.journey.merge({"step":"tap","board":"first","copied":"full","claim":"aunt",
		"elapsed":189.0,"position":[0,9.9,0,0]},true)
	await game._continue(kept)
	if not await game.plays.offer("secret"):
		return
	var pos: Vector3 = game.main.player.global_position - Cases.East.ORIGIN
	if not check(pos.z < -22.0 and absf(pos.x-6.0) < 4.0, "Continue can reach the younger sister inside the closed yard"):
		print("RESUMED_OUTSIDE ", pos)
		return
	if not check(await game.plays.tea_again("place","one"), "complete tea and write in the book after recovery"):
		return
	await game.plays.last_pages()
	var record := Save.read(Story.playable)
	check(record.beat == "after" and record.journey.step == "done" and record.journey.entry == "place"
		and record.journey.answer == "one" and record.journey.board == "first" and record.journey.copied == "full",
		"recovery keeps the old slate, copied sheet, new entry and knock")
