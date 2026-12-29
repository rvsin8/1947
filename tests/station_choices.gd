extends "res://tests/observe_campaign.gd"
## These fixtures start the real station callbacks without walking the streets.
## The same reply IDs recur in different conversations. Match the full line
## to its speaker's menu before accepting the actual input event.
const Cases := preload("res://tests/checks.gd")
const Words := Story.MorningText
const Morning := Story.Morning
var game: Cases
var day: Morning
var choices := {}
var events := []


func _run() -> void:
	await process_frame
	_group = "station_choices"
	game = Cases.new(self)
	await _carriage()
	if failed.is_empty() and not "carriage" in OS.get_cmdline_user_args():
		await _source()
		await _ask_him()
		await _family()
		for role: String in Words.REPLIES:
			for row: Array in Words.REPLIES[role]:
				check(choices.has(role + "/" + row[0]), "answered " + role + "/" + row[0])
		check(choices.has("grandfather/found"), "the change of reply after finding the shoes")
	await game.end_game()
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	print("STATION_CHOICES ", JSON.stringify(choices.keys()))
	_report()


func _start(kept := {}) -> void:
	day = await game._train_start(kept)
	game.main.story.happened.connect(func(kind: String, id: String) -> void:
		if kind == "said":
			events.append(id))


func _save() -> Dictionary:
	game.main._pause()
	var kept := Story.SaveGame.read(Story.playable)
	game.main._resume()
	return kept


func _answer(menu: String, id: String) -> bool:
	var label := menu + "/" + id
	if not await game.robot.until(func() -> bool: return game.main.story.choosing(), 68., "offered " + label):
		return false
	var text: Array = [Words.SHOES_REPLY] if id == "found" else Words.REPLIES[menu]
	var matches: Array = game.main.story.reply.lines.filter(func(row: Array) -> bool:
		return row[0] == id and row in text)
	if not check(matches.size() == 1, label + " offered once with the right wording"):
		return false
	events.clear()
	await game.plays.answer(id)
	if not same(events, [id], "chose " + label + " exactly once"):
		return false
	choices[label] = true
	return true


func _chat(role: String, id: String, more := []) -> void:
	day.call("_talk_to_" + role)
	if not await _answer(role, id):
		return
	for pair: Array in more:
		if not await _answer(pair[0], pair[1]):
			return
	await game.robot.until(func() -> bool:
		return not game.main.story.speaking and not game.main.story.choosing() and not day._busy and day.home.held == "",
		75., "the end of " + role + "/" + id)
	check(game.main.player.can_move and game.main.player.can_look, "released after " + role + "/" + id)


func _carriage() -> void:
	await _start()
	game._advance(day, 513.0)
	game.main.player.place(Vector3(-13.18, 1, 53.92), 0)
	var before := _save()
	if not await game.robot.until(func() -> bool: return game.main.story.choosing(), 32., "the woman asks who is here"):
		return
	var interrupted := _save()
	if not check(not interrupted.hour.asked_with, "pausing before the child replies keeps the question open"):
		return
	for option: Array in Words.REPLIES.who_with:
		var id: String = option[0]
		await _start(interrupted if id == "carriage" else before)
		if not await _answer("who_with", id):
			return
		await game.plays.quiet()
		check(Words.ANSWERS["woman_" + id][1] in "\n".join(game.robot.heard), "she answers " + id)
		var replied := _save()
		check(replied.hour.asked_with, "the answered question is saved")
		if id == "carriage":
			await _start(replied)
			await game.robot.rest(10.0)
			check(not game.main.story.choosing() and not Words.SCENES.woman_asks[0][1] in "\n".join(game.robot.heard),
				"the woman does not repeat an answered question")


func _source() -> void:
	await _start()
	await _chat("father", "nothing")
	await _chat("father", "when")
	check(game.main.story.knots.knows("train_late", Morning.T), "Father gives the date")
	game._advance(day, 430.0)
	await _chat("keeper", "bye")
	await _chat("keeper", "train")
	same(day._knows_time(), "keeper", "the keeper knows only the time")
	await _chat("father", "train", [["half", "find_out"]])
	check(day.told_half and not day.home.knows(), "Father waits for a source")
	game._advance(day, 460.0)
	await _chat("lampman", "bye")
	await _chat("lampman", "train", [["lampman_more", "thanks"]])
	check(not day.from_keeper and not game.main.story.knots.knows("train_lamp", Morning.C), "thanking him early does not supply a source")
	await _chat("lampman", "train", [["lampman_more", "how"], ["lampman_more", "since"]])
	check(game.main.story.knots.parts("train_lamp") == Cases.Facts.ALL, "the source and date complete the new time")
	var complete := _save()
	for parent: String in ["mother", "father"]:
		await _start(complete)
		await _chat("father", "train", [["with_whom", parent]])
		var believed := _save()
		check(day.home.knows() and believed.hour.house.said_with == parent, "Father remembers who is to take Kiran")
		await _start(believed)
		check(day.home.knows() and day.home.said_with == parent, "the plan survives Continue")


func _ask_him() -> void:
	await _start()
	game._advance(day, 460.0)
	await _chat("keeper", "train")
	var report := _save()
	for present in [true, false]:
		if not present:
			await _start(report)
			game._advance(day, 486.0)
		await _chat("father", "train", [["half", "ask_him"]])
		await game.robot.until(func() -> bool: return day.home.doing.father in ["ties", "ahead"], 65., "Father checks at the shelter")
		same(day.home.knows(), present, "he can only verify the report while the lampman is there")


func _family() -> void:
	await _start()
	for role: String in ["teaman", "reader"]:
		for id: String in ["bye", "time", "train"]:
			await _chat(role, id)
	await _chat("reader", "read")
	check("paper" in day._said_once and day.lost >= 18., "reading takes eighteen minutes and cannot be repeated")
	await _chat("grandfather", "nothing")
	await _chat("grandfather", "shoes")
	game.main.story._on_learned("he_stays", Morning.W)
	await _chat("grandfather", "stay")
	await day._find_shoes()
	await _chat("grandfather", "found")
	check(day.home.doing.grandfather in ["rises", "walks"], "knowing why he remained changes his mind")
