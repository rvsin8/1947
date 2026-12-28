extends "res://scripts/world/lahore_stage.gd"
## The game's own stage with the old city on it, for looking at the slice without changing the game.
## The patches in docs/map-dec28/ do the same to lahore_stage.gd itself.

const City := preload("res://scripts/world/old_city/old_city.gd")


func tasks() -> Array[Callable]:
	var work := super()
	# With the patch applied the stage already brings it.
	if get_script().get_base_script().get_script_constant_map().has("OldCity"):
		return work
	var last: Callable = work.pop_back()
	work.append_array(City.new().tasks(self))
	work.append(last)
	return work
