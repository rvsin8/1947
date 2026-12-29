extends Node3D
## Somebody who crosses a platform and is gone: no name, no collider, no thoughts, only a pace. The timetable moves this
## node (world/rail/boarding.gd); the figure on it reads the same few words that it reads from a Person.

const Face := preload("res://scripts/core/face.gd")
const Figure := preload("res://scripts/cast/figure.gd")
const Stride := preload("res://scripts/world/stride.gd")

var role := "Somebody"
var figure := ""
## [whose clothes, whose face, what the dye adds]
var clothes: Array = []
var eye := 1.55
var seated := false
var walking := false
var gaze: Variant = null
var performance: Variant = null

var _holder: Node3D
var _arms: Variant = null
var _carried := {}
var _look := Vector2.ZERO
var _face := Face.new()
var _steps: Stride
var _gait := 0.0
var _stride := 0.0


func dress(asset: String, wears: Array, size: float, feet: Stride) -> void:
	figure = asset
	clothes = wears
	_steps = feet
	_holder = Node3D.new()
	_holder.scale = Vector3.ONE * size
	add_child(_holder)
	var new := Figure.new()
	new.person = self
	add_child(new)


## How far into a step, and how much of one it is.
func go(moving: float, stride: float) -> void:
	_gait = moving
	_stride = stride


func wearing_shoes() -> bool:
	return true


func _process(delta: float) -> void:
	_face.advance(delta)
