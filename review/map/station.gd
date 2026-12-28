extends "res://scripts/world/rail/station.gd"
## The game's own station with the old city's road, for the preview. The patches in docs/map-dec28/ do this in
## station.gd itself.

const Approach := preload("res://scripts/world/old_city/rail_approach.gd")


func _build_yard() -> void:
	super()
	if not get_script().get_base_script().get_script_constant_map().has("OldCityRoad"):
		Approach.dress(self)
