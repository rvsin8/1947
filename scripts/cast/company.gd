extends Node
## Gives the people of the story their new figures, and cues the few movements that belong to a moment. One node of this
## kind anywhere in the tree is all the integration there is: it watches for Persons and changes none of the game's
## scripts. It never writes to the story, and its chance numbers are its own, so a play-through with it and one without
## it run alike. Remove the node and everybody has their old figure again.

const Cast := preload("res://scripts/cast/cast.gd")
const Figure := preload("res://scripts/cast/figure.gd")
const Person := preload("res://scripts/world/person.gd")
const Story := preload("res://scripts/story/story.gd")

## The station, as seen from the family's yard: beyond the lane door and the roofs.
const STATION := Vector3(-14.0, 2.4, 48.0)
## Seconds between two of the same movement, at least and at most.
const PAUSE := {&"shawl": Vector2(26.0, 55.0), &"glance": Vector2(21.0, 44.0)}
## Where she stands when there is something to fold: beside the trunk.
const BY_TRUNK := Vector3(-0.82, 0.0, -1.95)
## What the child does with somebody that a hand has a part in: coins, salt, a cup. Where the two sisters hold hands,
## world/family/handclasp.gd leads both.
const HANDS: Array[String] = ["give", "deliver", "buy", "drink", "grandfather", "in", "pour"]

var figures: Array[Figure] = []
var story: Node

var _next := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "Company"
	_rng.seed = 1947
	get_tree().node_added.connect(_meet)
	_find(get_tree().root)


func _exit_tree() -> void:
	for figure in figures:
		if is_instance_valid(figure):
			figure.give_back()
			figure.queue_free()
	figures.clear()


func _find(from: Node) -> void:
	_meet(from)
	for child in from.get_children():
		_find(child)


func _meet(node: Node) -> void:
	if node is Story:
		story = node
		if not node.touched.is_connected(_touched):
			node.touched.connect(_touched)
	elif node is Person:
		# Somebody may be gone again before their turn comes.
		_dress.call_deferred(node.get_instance_id())


## The other's hand comes to the child's, wherever she stands, and not to a mark on the floor.
func _touched(spot: RefCounted) -> void:
	if not (spot.id in HANDS or str(spot.id).begins_with("serve_")) or not spot.at is Person:
		return
	var player: Node3D = story.get("player")
	for figure in figures:
		if is_instance_valid(figure) and figure.person == spot.at and figure.wearing() and is_instance_valid(player):
			figure.bearing.give_hand(hands_of(player), 1.6 if spot.hold <= 0.0 else 2.2)


## Where the child holds her own hands: in front of her, at the height of her ribs.
static func hands_of(player: Node3D) -> Vector3:
	var ahead := -player.global_basis.z
	ahead.y = 0.0
	return player.global_position + ahead.normalized() * 0.30 + Vector3.UP * (0.62 * player.call("eyes").y - 0.62 * player.global_position.y)


func _dress(id: int) -> void:
	var person := instance_from_id(id) as Node3D
	if is_instance_valid(person) and person.is_inside_tree() and not person.is_queued_for_deletion():
		var figure := Cast.attach(person)
		if not figure in figures:
			figures.append(figure)


func _process(delta: float) -> void:
	figures = figures.filter(func(f: Variant) -> bool: return is_instance_valid(f))
	if not is_instance_valid(story):
		return
	var player: Variant = story.get("player")
	var beat: String = story.get("beat")
	for figure in figures:
		if figure.wearing() and figure.person.visible:
			_cue(figure, beat, delta)
			# Whoever turns away before a thing has changed hands is not reached after.
			if figure.bearing.hand_at != null and is_instance_valid(player):
				if (player as Node3D).global_position.distance_to(figure.person.global_position) > 2.7:
					figure.bearing.withdraw()
				else:
					figure.bearing.hand_at = hands_of(player)


func _cue(figure: Figure, beat: String, delta: float) -> void:
	var person := figure.person
	var still: bool = not person.get("walking") and float(person.get("_gait")) < 0.02 and (person.get("_carried") as Dictionary).is_empty()
	match figure.who:
		"mother":
			# Packing on the Sunday and on the morning of the train.
			var packs := beat == "bundle"
			var morning: Variant = story.get("morning")
			if beat == "train" and is_instance_valid(morning) and morning.get("home") != null:
				packs = morning.home.doing.get("mother", "") == "packs"
			packs = packs and still and person.position.distance_to(BY_TRUNK) < 0.4 and not _speaks(person)
			if packs and figure.performing() != &"fold":
				figure.perform(&"fold")
			elif not packs and figure.performing() == &"fold":
				figure.stop()
		"grandfather":
			_sometimes(figure, &"shawl", still and not _speaks(person), delta)
		"sister":
			if beat in ["train", "august"]:
				_sometimes(figure, &"glance", still and not _speaks(person), delta, STATION)


func _speaks(person: Node3D) -> bool:
	return float(person.get("_face").expression.y) > 0.03


func _sometimes(figure: Figure, movement: StringName, may: bool, delta: float, at: Variant = null) -> void:
	var pause: Vector2 = PAUSE[movement]
	if not _next.has(figure):
		_next[figure] = _rng.randf_range(pause.x * 0.25, pause.y * 0.5)
	if may:
		_next[figure] -= delta
	if _next[figure] <= 0.0 and may and figure.performing() == &"":
		_next[figure] = _rng.randf_range(pause.x, pause.y)
		figure.perform(movement, at)
