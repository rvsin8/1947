extends Node3D
## A pair of door or gate leaves. Stands in its opening, facing +z, and swings open towards +z.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Solid := preload("res://scripts/world/solid.gd")

signal moved(open: bool)

## 0 shut, 1 wide open.
var openness := 0.0:
	set(value):
		openness = value
		_pose()
var is_open: bool:
	get:
		return _wanted > 0.5

var _leaves: Array[Node3D] = []
var _wide := 0.5
var _swing := 1.75
var _blocker: StaticBody3D
var _wanted := 0.0
var _tween: Tween


func setup(asset: String, leaf_wide: float, tall: float, swing_deg := 100.0) -> void:
	_wide = leaf_wide
	_swing = deg_to_rad(swing_deg)
	if asset == "door_leaf":
		add_child(AssetFactory.create("door_frame", {"wide": leaf_wide * 2.0, "held": true}))
	for i in 2:
		var leaf := AssetFactory.create(asset, {"wide": leaf_wide - 0.004, "tall": tall, "leaf": i, "held": true})
		add_child(leaf)
		_leaves.append(leaf)
	_blocker = Solid.box(self, Vector3(0, tall * 0.5, 0), Vector3(leaf_wide * 2.0, tall, 0.12))
	_pose()


## A thing on one leaf must travel with it when the door opens.
func hang(item: Node3D, leaf: int, at: Vector3) -> void:
	_leaves[leaf].add_child(item)
	item.position = at


## Swings the leaves over `seconds`; at once if 0.
func swing(open: bool, seconds := 1.4) -> void:
	_wanted = 1.0 if open else 0.0
	if _tween != null:
		_tween.kill()
	_block(not open)
	if seconds <= 0.0 or not is_inside_tree():
		openness = _wanted
	else:
		_tween = create_tween()
		_tween.tween_property(self, "openness", _wanted, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	moved.emit(open)


func _block(on: bool) -> void:
	if _blocker != null:
		_blocker.collision_layer = Solid.Layer.WORLD if on else 0


func _pose() -> void:
	if _leaves.size() < 2:
		return
	_leaves[0].position = Vector3(-_wide, 0, 0)
	_leaves[0].rotation.y = -_swing * openness
	_leaves[1].position = Vector3(_wide, 0, 0)
	_leaves[1].rotation.y = PI + _swing * openness * 0.94
