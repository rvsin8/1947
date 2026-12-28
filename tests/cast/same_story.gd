extends "res://tests/family_performance/rehearsal.gd"
## The rehearsal of the doll and the shoes with the new figures on. Its "Gameplay trace" has to be the same line as that
## of res://tests/family_performance/rehearsal.gd, which samples places, facing, sight and the household's own record.

const Company := preload("res://scripts/cast/company.gd")


func _initialize() -> void:
	root.add_child.call_deferred(Company.new())
	super()
