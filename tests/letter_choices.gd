extends "res://tests/observe_campaign.gd"
## Target choices omitted by the two uninterrupted walks. Start each section
## at a real checkpoint boundary, with the child's earlier knowledge supplied.
const Cases := preload("res://tests/checks.gd")
var game: Cases


func _run() -> void:
	await process_frame
	_group = "letter_choices"
	game = Cases.new(self)
	await _tea()
	await _july()
	await _write("gate", "gate", "before")
	await _write("still", "still", "thursday")
	await game.end_game()
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	_report()


func _tea() -> void:
	await game._continue({"beat":"radio", "doings":{"tea":["mother", "father", "grandfather"]}})
	await game.plays.answer("two")
	await game.robot.until(func() -> bool: return game.main.story.doings.tap == "two", 2., "the sisters' signal")
	var kept := Story.SaveGame.read(Story.playable)
	same(kept.doings.tap, "two", "the two taps are saved")
	await game._continue(kept)
	await game.robot.rest(4.)
	check(game.main.story.doings.tap == "two" and not game.main.story.choosing(), "Continue preserves the signal")


func _july() -> void:
	var kept := game.night_with(["quiet_door", "train_lamp"])
	kept.beat = "tell"
	await game._continue(kept)
	await game.robot.rest(.55)
	var s: Story = game.main.story
	if not check(s.knots.tied() == ["quiet_door"], "the damaged corner is cleared without discarding the good one"):
		return
	s.kerchief._marks[0].grab_focus()
	await game.robot.tap(KEY_E)
	if await game.plays.beat("bundle", 50.):
		same(s.told, "quiet_door", "the surviving knot still answers Father")


func _write(what: String, how: String, when: String) -> void:
	var data := game.night_with(["dyers_gate", "noise_passes"])
	data.merge({"beat":"line", "way":"dawn", "post":{"stage":"write"}}, true)
	await game._continue(data)
	var draft := {}
	var answers := {"what":what, "how":how, "when":when}
	for key: String in answers:
		await game.plays.answer(answers[key])
		draft[key] = answers[key]
		var kept := Story.SaveGame.read(Story.playable)
		same(kept.post.writing, draft, "wet ink persisted through " + key)
	if not await game.plays.offer("give_card", 60.):
		return
	var d: Story.Doings = game.main.story.doings
	check(d.card == draft and not d.claimed and d.card_worth() == "whole", "the dated " + what + " card is ready")
	check(Story.Text.AFTER_CARD[what].whole in Cases.Aftermath.lines("dawn", d, game.main.story.knots), "Masi gets the " + what + " account")
