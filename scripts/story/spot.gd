extends RefCounted
## A place where E does something: talk, knock, lift a bar, put out a lamp.

var id := ""
var words := ""
## Where it is: a Vector3 or a Node3D.
var at: Variant = Vector3.ZERO
var reach := 1.9
## A precise look just beyond reach may ask for a step, never an action.
var approach := ""
## Seconds that E must be held; 0 for a press.
var hold := 0.0
## Let the child see her hands above the prompt during close work.
var below_hands := false
## The child must be low down.
var low := false
## Called when it is done.
var act: Callable
## Asked before it is offered; not set means always.
var when: Callable


func _init(new_id: String, new_words: String, new_at: Variant, new_act: Callable) -> void:
	id = new_id
	words = new_words
	at = new_at
	act = new_act


func reaching(metres: float) -> RefCounted:
	reach = metres
	return self


func holding(seconds: float) -> RefCounted:
	hold = seconds
	return self


func only(ask: Callable) -> RefCounted:
	when = ask
	return self


func place() -> Vector3:
	if at is Node3D:
		var n := at as Node3D
		return n.call("eyes") if n.has_method("eyes") else n.global_position
	return at


func offered() -> bool:
	if at is Node3D and not (is_instance_valid(at) and (at as Node3D).is_visible_in_tree()):
		return false
	return not when.is_valid() or bool(when.call())
