extends "res://tests/run_tests.gd"
## Select each standard conversation reply through both touch and the D-pad
## at small landscape size. This isolates input delivery from the rules that
## decide when the conversation happens. The campaign walks test those rules.
const Cases := preload("res://tests/checks.gd")
const Story := preload("res://scripts/story/story.gd")
const EastText := preload("res://scripts/story/crossing_text.gd")
const RoadText := preload("res://scripts/story/passage_text.gd")
const Phone := preload("res://scripts/story/operator.gd")
const WindowLine := preload("res://scripts/story/green_window.gd")
var _answers := []


func _run() -> void:
	await process_frame
	_group = "reply_matrix"
	root.size = Vector2i(667,331)
	var game := Cases.new(self)
	await game.start_game()
	game.main._close_cover()
	var s: Story = game.main.story
	s.happened.connect(func(kind: String, value: String) -> void:
		if kind == "said":
			_answers.append(value))
	Cases.Settings.text_size = 1.6
	Cases.Lettering.fit_to(root,true)
	var menus := {
		"cups":Story.Tea.REPLY, "phone":Phone.DIAL, "window":WindowLine.ROOM,
		"road":RoadText.NAME, "slate":EastText.NAME, "quilt":EastText.MESSAGE, "arch":EastText.IDENTITY,
	}
	for id: String in Story.Text.REPLIES:
		menus["home_" + id] = Story.Text.REPLIES[id]
	for id: String in Story.MorningText.REPLIES:
		menus["station_" + id] = Story.MorningText.REPLIES[id]
	menus["station_found"] = [Story.MorningText.SHOES_REPLY] + Story.MorningText.REPLIES.grandfather.filter(
		func(line: Array) -> bool: return line[0] != "shoes")
	_add_card_and_bundle(menus, s)
	var tries := 0
	for mode: String in ["touch","controller"]:
		for id: String in menus:
			var rows: Array = menus[id]
			for i in rows.size():
				tries += 1
				if not await _choose(game, rows, i, mode, id):
					break
			if not failed.is_empty():
				break
		if not failed.is_empty():
			break
	print("REPLY_MENUS ", menus.size(), " INPUT_TRIALS ", tries)
	await game.end_game()
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	_report()


func _add_card_and_bundle(menus: Dictionary, s: Story) -> void:
	# Cards offer the shut gate or the way through it, never both at once.
	var card := Story.Seventeenth.new(s)
	for gate: String in ["gate", "shut"]:
		menus["write_" + gate] = card._lines("what", [gate,"door","road","still","well"])
	for what: String in Story.Text.CARD.what:
		if what == "well":
			continue
		var how: Array[String] = ["seen","none"]
		if Story.Text.CARD.how.has(what):
			how.insert(1, what)
		menus["source_" + what] = card._lines("how", how)
	menus["when"] = card._lines("when", ["today","none"])
	for when: String in ["thursday","before"]:
		menus["when_" + when] = card._lines("when", ["today",when,"none"])
	card.free()
	var bundle := Story.Packing.new(s)
	var facts := Story.Text.IN_OTHER_WORDS.keys()
	for person: String in Story.Doings.PEOPLE:
		for first in range(0, facts.size(), Story.Packing.MOST_WORDS):
			var options := []
			for fact: String in facts.slice(first, first + Story.Packing.MOST_WORDS):
				options.append([fact, bundle._what(person, fact)])
			options.append(["nothing", Story.Text.BLANKETS])
			menus["bundle_" + person + str(first)] = options
	bundle.free()


func _choose(game: Cases, rows: Array, i: int, mode: String, id: String) -> bool:
	var target: String = rows[i][0]
	var label := mode + " " + id + "/" + target
	var s: Story = game.main.story
	var r := game.robot
	_answers.clear()
	game.main.player.can_move = true
	game.main.player.can_look = true
	s.ask(rows)
	await r.rest(0.43)
	if not check(s.reply != null and not game.main.player.can_move and not game.main.player.can_look, label + " holds movement"):
		return false
	game._all_inside(label)
	if mode == "touch":
		await r.touch_on(s.reply._buttons[i])
	else:
		for n in i:
			await r.button(JOY_BUTTON_DPAD_DOWN)
		await r.button(JOY_BUTTON_A)
	await r.rest(0.1)
	if not same(_answers, [target], label + " selects exactly once"):
		return false
	return check(s.reply == null and game.main.player.can_move and game.main.player.can_look, label + " releases movement")
