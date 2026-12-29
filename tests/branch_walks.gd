extends "res://tests/observe_campaign.gd"
## Rare decisions and the objectives they unlock. Seed only the approach
## to each situation. The actual dialogue, departures, controls and
## consequences run through the live campaign.
const Cases := preload("res://tests/checks.gd")
const Morning := Story.Morning
var game: Cases


func _run() -> void:
	await process_frame
	_group = "branch_walks"
	game = Cases.new(self)
	await _incomplete_news()
	await _step_down()
	await _remember()
	await _decline()
	await game.end_game()
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	_report()


func _wait_aim(id: String, limit := 35.0) -> bool:
	return await game.robot.until(func() -> bool:
		return game.main.hud.aim_text == Story.MorningText.AIMS[id], limit, "objective " + id)


func _incomplete_news() -> void:
	var m := await game._train_start()
	# The child has only heard the new time, without a source.
	game.main.story._on_learned("train_lamp", Morning.W)
	await game.robot.go([Vector2(-0.65, -0.42)] + Cases.Plays.OUT_ON_SUNDAY.slice(0, 2))
	if not await game.robot.use("father"):
		return
	await game.plays.answer("train")
	await game.plays.answer("find_out", 70.0)
	if await _wait_aim("find_out"):
		game.main.story.checkpoint()
		var kept := Story.SaveGame.read()
		check(m.told_half and not m.home.knows() and kept.hour.told_half, "the incomplete report is remembered")


func _seat(m: Node, role: String) -> void:
	var seat: Array = Morning.Household.INSIDE[role]
	if m.home.apart and role in Morning.Household.ELSEWHERE:
		seat = Morning.Household.ELSEWHERE[role]
	game.main.story.person(role).stand(seat[0], seat[1])
	m.home.begin(role, "holds" if role == "father" else "aboard")


func _step_down() -> void:
	var m := await game._train_start()
	# Father holds a place for Mother, who cannot make this train.
	m.clock.set_to(Morning.Household.LAST_MINUTE - 0.2)
	m.train.stand_at(m.clock.minute)
	_seat(m, "father")
	game.main.player.place(Vector3(-13.18, 1, 53.92), 0)
	if not await _wait_aim("get_off", 6.0):
		return
	check(m.home.child_aboard() and not m.home.aboard("father"), "Father leaves first")
	await game.robot.go([Vector2(-13.18, 51.9)])
	check(not m.home.child_aboard(), "walked back down to the platform")
	await game.robot.until(func() -> bool: return m.how == "missed", 16.0, "stayed together")


func _remember() -> void:
	var m := await game._train_start()
	await game.robot.go([Vector2(-0.65, -0.42)])
	await game.robot.use("mother")
	if not await game.robot.until(func() -> bool: return "meeting" in m.from_mother, 35.0, "Mother's meeting point"):
		return
	# The parents are in different carriages and the child sees them leave.
	m.clock.set_to(519.9)
	m.train.stand_at(m.clock.minute)
	m.home.apart = true
	for role: String in ["father", "mother", "sister"]:
		_seat(m, role)
	game.main.player.place(Morning.Station.UNDER_CLOCK + Vector3(0, 0, 1.3), 0)
	if not await _wait_aim("clock", 90.0):
		return
	same(m.how, "found", "the child is left behind")
	if not await game.plays.offer("stand") or not await game.robot.use("stand"):
		return
	check(m._busy and not game.main.player.can_move, "the child waits under the clock")
	m.clock.set_to(Morning.FATHER_BACK - 0.1)
	await game.robot.until(func() -> bool: return m.sat_under_clock and m.home.met, 45.0, "Father finds the child under the clock")


func _decline() -> void:
	# Resume at the carriage door before Naseem has asked her question.
	var data := game.arrival("five")
	data.beat = "passage"
	data.journey.road = {"time":59, "where":[-13.18,-.54,0,-14], "seen":["start"]}
	await game._continue(data)
	var p := game.plays
	if not await p.offer("naseem") or not await game.robot.use("naseem"):
		return
	await p.answer("declined", 50.0)
	if not await p.arrive_east("blank"):
		return
	var j: RefCounted = game.main.story.journey
	check(j.road.offer == "declined" and j.road.scrap == "" and not j.name_known(), "no cloth or public name on arrival")
	if not await p.fill_cup() or not await p.drink("refuse") or not await p.pass_arch("quiet"):
		return
	check(j.claim == "quiet" and j.public_question and j.by_washing(), "silence leads through the washing")
	game.main.story.checkpoint()
	var kept := Story.SaveGame.read()
	check(kept.journey.claim == "quiet" and kept.journey.road.offer == "declined", "both decisions reach the checkpoint")
