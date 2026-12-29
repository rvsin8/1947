extends "res://tests/observe_campaign.gd"
## godot --headless --fixed-fps 60 --script res://tools/coin_return.gd
## Interrupt the conversation after Mother gets her coins back. Continue
## should offer a reachable handover and preserve the child's other knot.
const Cases := preload("res://tests/checks.gd")
const AIM := "Return the coins to Mother."


func _run() -> void:
	await process_frame
	_group = "coin_return"
	var game := Cases.new(self)
	await _return_empty(game)
	await game.end_game()
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	_report()


func _return_empty(game: Cases) -> void:
	await game._continue(game._at_six(239.3, Vector3(-2.2, 0, 2.75)))
	if not await game.plays.beat("errand_back", 10.):
		return
	var s: Story = game.main.story
	if not await game.robot.until(func() -> bool: return s.shops.live, 10., "the shutter closes"):
		return
	check(s.doings.errand == "shut" and s.knots.is_tied("coins"), "the child still has both coins")
	if not await game.robot.go([Vector2(0.05, 2.6), Vector2(-0.2, 1.8)]) or not await game.robot.use("deliver"):
		return
	if not await game.robot.until(func() -> bool: return s.doings.errand == "empty" and s.speaking, 5., "Mother replies"):
		return
	var here := game.robot.at()
	game.main._pause()
	var kept := Story.SaveGame.read(Story.playable)
	game.main._resume()
	if not check(kept.beat == "errand_back" and kept.doings.errand == "empty" and "coins" not in kept.knots.corners,
			"the pause kept the result of the handover"):
		return
	await game._continue(kept)
	s = game.main.story
	if not await game.robot.until(func() -> bool: return game.main.hud.aim_text == AIM, 8., AIM):
		return
	check(here.distance_to(game.robot.at()) < .2 and game.main.player.can_move, "Continue returns to the same spot")
	check(not s.spots.any(func(spot) -> bool: return spot.id == "borrow"), "the neighbour cannot lend a second time")
	if not await game.plays.offer("deliver", 8.) or not await game.robot.use("deliver"):
		return
	if not await game.robot.until(func() -> bool: return s.beat == "tell" and s.kerchief != null, 50., "Father's question"):
		return
	var next := Story.SaveGame.read(Story.playable)
	check(next.beat == "tell" and next.doings.errand == "empty" and next.doings.coin == "", "no spurious purchase")
	check(s.knots.is_tied("quiet_door") and not s.knots.is_tied("coins"), "only the correct knot remains")
	check(s.beat in _events[_group].checkpoint and AIM in _events[_group].objective, "observed the recovered objective and next checkpoint")
