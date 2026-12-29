extends "res://tests/observe_campaign.gd"
## godot --headless --fixed-fps 60 --script res://tools/sunday_reports.gd
## From the Sunday bundle checkpoint, carry three different pieces of news
## down the lane. The second save includes what Kiran heard Grandfather
## say to Mother. The player walks to each listener before answering.
const Cases := preload("res://tests/checks.gd")


func _run() -> void:
	await process_frame
	_group = "sunday_reports"
	var game := Cases.new(self)
	await _walk(game, {"neighbour":"road_shut", "reader":"lamp_man", "carter":"station_road"},
		{"neighbour":"warns", "reader":"gate", "carter":"road"})
	await _walk(game, {"neighbour":"he_stays", "reader":"line_known", "carter":"no_one_moves"},
		{"neighbour":"asks_him", "reader":"", "carter":""})
	await game.end_game()
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	_report()


func _walk(game: Cases, reports: Dictionary, outcomes: Dictionary) -> void:
	var kept := game.night_with(reports.values(), {"carried":["seeds", "doll", "key"]})
	kept.beat = "bundle"
	kept.packing = {"phase":"lane", "elapsed":90., "child":[.05,0.,1.8,0.,0.,false]}
	if "he_stays" in kept.knots.heard:
		kept.knots.heard.he_stays.month = Cases.Facts.AUGUST
		kept.packing.alone = true
	await game._continue(kept)
	await game.robot.rest(.6)
	await game.plays.goodbyes(reports, false)
	if not check(game.main.hud.aim_text == Story.Text.AIMS.go_home, "all three conversations released the child"):
		return
	var reopened := await game._reopen_pack()
	if reopened == null:
		return
	var s: Story = game.main.story
	for who: String in reports:
		if not check(s.doings.told.has(who), "remember what was said to " + who):
			continue
		same(s.doings.told[who], {"fact":reports[who], "whole":true}, "the news and its source reach " + who)
		same(s.doings.outcome(who), outcomes[who], "the remembered consequence for " + who)
	same(s.grandfather_settled(), reports.neighbour == "he_stays", "the neighbour acts only when she has heard about Grandfather")
