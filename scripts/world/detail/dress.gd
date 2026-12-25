extends Node3D
## Dresses the finished world: takes away a few plain parts and puts finer ones in their place, and adds
## what makes a lane look lived in. LahoreStage calls this once, after everything else is built.
## Nothing here changes where anybody can walk, except for a few things that stand against walls.

const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Furnish := preload("res://scripts/world/detail/furnish.gd")
const Growth := preload("res://scripts/world/detail/growth.gd")
const Washing := preload("res://scripts/world/detail/washing.gd")
const Ground := preload("res://scripts/world/detail/ground.gd")

## Where water is spilt in the courtyard: by the pots and round the pump. As in Ground.WET.
const COURT_WET: Array = [[3.5, 3.55, 0.75, 0.55], [3.75, -3.5, 0.7, 0.45], [0.75, -4.0, 0.45, 0.35]]

var stage: Node3D


func dress(world: Node3D) -> void:
	stage = world
	name = "Detail"
	world.add_child(self)
	_lay_ground()
	Fronts.build(self, stage)
	Furnish.furnish(self, stage)
	Washing.hang_anew(stage)
	Growth.grow(self, stage)


## The lanes get one ground instead of several sheets, and the floors a finer one.
func _lay_ground() -> void:
	for old: Node in stage.lane.get_children():
		if not old is Node3D or not old.has_node("ground"):
			continue
		if (old as Node3D).position.y < -0.05:
			old.free()
		else:
			# A room: its crumbs stay, the sheet under them is replaced.
			var size := (old.get_node("ground") as MeshInstance3D).mesh.get_aabb().size
			old.get_node("ground").free()
			Ground.floor_of(self, (old as Node3D).position, Vector2(size.x, size.z), [[0.9, 1.6, 0.7, 0.3]])
	Ground.lanes(self)
	var court := stage.get_node("Courtyard/courtyard_floor")
	court.get_node("ground").free()
	Ground.floor_of(self, Vector3.ZERO, Vector2(9.1, 9.1), COURT_WET)
	stage.get_node("Town/street").free()
	Ground.street(self)
