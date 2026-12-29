extends "res://tests/run_tests.gd"
## Observe the actual scenes created by run_tests without changing the player,
## game clock, prompts or saves. A menu of replies is not a chosen reply.
const Story := preload("res://scripts/story/story.gd")
var _events := {}
var _previous := ""
var _step := ""
var _aim := ""


func _initialize() -> void:
	node_added.connect(_observe)
	super()


func _observe(node: Node) -> void:
	if node is Story:
		node.beat_began.connect(_beat.bind(node))
		node.happened.connect(_interaction.bind(node))
		node.ticked.connect(_observe_step.bind(node))
		node.finished.connect(_mark.bind("finish", "cover"))
		node.tree_exiting.connect(_reset)
	elif node is Story.Morning:
		node.departed.connect(func(how: String) -> void: _mark("departure", how))


func _reset() -> void:
	_previous = ""
	_step = ""
	_aim = ""


func _mark(kind: String, value: String) -> void:
	if value.is_empty():
		return
	if not _events.has(_group):
		_events[_group] = {}
	if not _events[_group].has(kind):
		_events[_group][kind] = []
	var values: Array = _events[_group][kind]
	if value not in values:
		values.append(value)


func _beat(beat: String, story: Story) -> void:
	_mark("beat", beat)
	if not _previous.is_empty():
		_mark("edge", _previous + ">" + beat)
		if beat == "line":
			_mark("night", story.way)
	if story.save_ok:
		var kept := Story.SaveGame.read(Story.playable)
		check(kept.get("beat") == beat, "published checkpoint for " + beat)
		if kept.get("beat") == beat:
			_mark("checkpoint", beat)
	else:
		check(false, "could not save " + beat)
	_previous = beat
	if beat == "after":
		_mark("entry", story.journey.entry)
		_mark("completed_route", story.journey.route)
	if beat == "august":
		_mark("missed", story.doings.missed)


func _interaction(kind: String, value: String, story: Story) -> void:
	if kind in ["shown", "said", "tied"]:
		_mark(kind, story.beat + "/" + value)


func _observe_step(_delta: float, story: Story) -> void:
	if story.hud.aim_text != _aim:
		_aim = story.hud.aim_text
		_mark("objective", _aim)
	if story.beat == "crossing" and story.journey.step != _step:
		_step = story.journey.step
		_mark("step", _step)


func _report() -> void:
	print("CAMPAIGN ", JSON.stringify(_events))
	super()
