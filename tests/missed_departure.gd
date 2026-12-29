extends "res://tests/observe_campaign.gd"
## In addition to the two walks from July, resume the two uncommon
## failure paths at the last moment. Only the prior conversation changes
## in the fixture. Use the actual clock, departure and transition.
const Cases := preload("res://tests/checks.gd")


func _run() -> void:
	await process_frame
	_group = "missed_departure"
	var game := Cases.new(self)
	var morning := await game._train_start()
	await game._wait_for_train(morning, 519.75)
	game.main._pause()
	var saved := Story.SaveGame.read(Story.playable)
	game.main._resume()
	if check(saved.get("beat") == "train" and saved.hour.minute >= 519.75
			and saved.hour.minute < 520, "captured a real last-minute pause"):
		for why: String in ["half", "late"]:
			_steps = 0
			var fixture := saved.duplicate(true)
			if why == "half":
				fixture.hour.told_half = true
			else:
				fixture.hour.house.told_at = 519.70
			morning = await game._train_start(fixture)
			if not await game.robot.until(func() -> bool: return morning.how != "", 4.0, "the whistle"):
				break
			same(morning.how, "missed", "nobody aboard")
			same(morning.cause, why, "cause of missing the train")
			if not await game.plays.beat("august", 240.0):
				break
			var night := Story.SaveGame.read(Story.playable)
			check(night.beat == "august" and night.doings.missed == why and night.mornings == ["missed"],
				"the cause reaches the next checkpoint once")
			var line: String = Story.MorningText.AUGUST[why][0][1]
			await game.robot.until(func() -> bool: return line in "\n".join(game.robot.heard), 14.0, "the family remembers " + why)
	await game.end_game()
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	_report()
