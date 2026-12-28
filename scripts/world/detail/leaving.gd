extends Node3D
## The house on the morning of 13 August, made ready to be left. The two quilts are off the line and
## rolled up, the radio is dark, and the bundle that was tied on Sunday stands on the tin trunk, under
## Father's eyes. Out of the blanket from the child's own bed Mother makes the second one. What was
## left out on Sunday is still where it was.
##
## Nothing here is kept with the story: all of it follows from what the family is doing, so that a
## morning taken up again shows the same yard.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const CourtFinish := preload("res://scripts/world/detail/court_finish.gd")
const Gather := preload("res://scripts/world/gather.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Solid := preload("res://scripts/world/solid.gd")

const TRUNK := Vector3(1.15, 0.02, 2.64)
## What lies before Mother on the bare bed.
const PILE := Vector3(-1.66, 0.475, -1.66)
## In the coach it keeps the family's places, on the floor by the door.
const BY_THE_DOOR := Vector3(-11.72, 1.0, 53.50)
## As they stand on the ground when nobody got away: Father's and Mother's.
const BACK: Array[Vector3] = [Vector3(0.10, 0.02, 2.62), Vector3(-0.98, 0.02, 0.34)]

var stage: Node3D
var red: Node3D
var checked: Node3D
var in_coach: Node3D
var pile: Node3D


## `left` is what did not come along on Sunday, each thing already in its place.
func build(world: Node3D, train: Node3D, left: Array[Node3D]) -> void:
	stage = world
	name = "Leaving"
	stage.add_child(self)
	var standing := Node3D.new()
	standing.name = "Standing"
	add_child(standing)
	var radio := _put("radio", Vector3(stage.radio_pos.x, stage.radio_pos.y - 0.17, stage.radio_pos.z), -90.0, {"dark": true}, standing)
	CourtFinish.fit_radio(radio, false)
	_put("trunk", TRUNK, 184.0, {"bare": true}, standing)
	_put("bedroll", Vector3(2.02, 0.02, 2.86), 71.0, {"cloth": "quilt"}, standing)
	if Gather.wanted():
		Gather.join(standing, [standing])
	red = _put("bundle", TRUNK + Vector3(-0.09, 0.47, 0.04), 30.0, {"size": 0.25, "cloth": "madder"})
	checked = _put("bundle", PILE, -24.0, {"size": 0.21, "cloth": "khes"})
	# It goes with the train.
	in_coach = _put("bundle", BY_THE_DOOR - train.position, 105.0, {"size": 0.23, "cloth": "madder"}, train)
	in_coach.visible = false
	pile = Node3D.new()
	pile.name = "Pile"
	add_child(pile)
	var high := 0.0
	for one: Array in [["quilt", 3, 4.0], ["madder", 2, -7.0], ["indigo", 2, 9.0]]:
		_put("folded_blanket", PILE + Vector3(-0.02, high, -0.10), 90.0 + one[2], {"cloth": one[0], "folds": one[1]}, pile)
		high += 0.041 * one[1]
	_put("ghara", PILE + Vector3(0.05, 0.0, 0.33), 20.0, {"stuff": "brass", "scale": 0.40}, pile)
	for thing in left:
		add_child(thing)
	Solid.box(self, Vector3(TRUNK.x, 0.25, TRUNK.z), Vector3(0.95, 0.50, 0.55), deg_to_rad(4.0))
	Solid.box(self, Vector3(2.02, 0.17, 2.86), Vector3(0.95, 0.32, 0.34), deg_to_rad(71.0))
	stage.put_away(true)


func _exit_tree() -> void:
	if is_instance_valid(in_coach):
		in_coach.queue_free()
	if is_instance_valid(stage) and stage.is_inside_tree():
		stage.blanket.visible = true
		stage.put_away(false)


## `home` is the Household. Whoever carries a bundle has taken it away from here.
func show_house(home: RefCounted) -> void:
	# Father puts it down to have his hands free for whoever comes after him, and takes it when he gets off.
	in_coach.visible = home.doing["father"] == "holds"
	var in_his_arms: Node3D = home.people["father"].held("bundle")
	if in_his_arms != null:
		in_his_arms.visible = not in_coach.visible
	# F9 looks ahead to August, where these things have places of their own.
	visible = stage.july.visible
	if not visible:
		return
	red.visible = home.at_home("father") and home.people["father"].held("bundle") == null
	stage.blanket.visible = not home.took_blanket
	var there: bool = home.at_home("mother") and home.people["mother"].held("bundle") == null
	checked.visible = there and home.took_blanket and home.doing["mother"] != "carries"
	pile.visible = there and not checked.visible


## Nobody got away, and both bundles are put down in the yard.
func back_home() -> void:
	stage.blanket.visible = false
	pile.visible = false
	red.position = BACK[0]
	checked.position = BACK[1]
	red.visible = true
	checked.visible = true


func _put(asset: String, at: Vector3, turn: float, params: Dictionary, parent: Node3D = self) -> Node3D:
	var made := AssetFactory.create(asset, params)
	made.position = at
	made.rotation_degrees.y = turn
	parent.add_child(made)
	return made
