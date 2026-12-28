extends "res://tests/run_tests.gd"
## The project's own tests, unchanged, with the new figures on everybody who has one:
##   godot --headless --path . --fixed-fps 60 --script res://tests/cast/with_cast.gd -- july packed_house shapes

const Company := preload("res://scripts/cast/company.gd")


func _initialize() -> void:
	root.add_child.call_deferred(Company.new())
	super()
