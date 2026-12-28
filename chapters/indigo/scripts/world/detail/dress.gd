extends Node3D
## Dresses the finished world: takes away a few plain parts and puts finer ones in their place, and adds
## what makes a lane look lived in. LahoreStage calls this once, after everything else is built.
## Nothing here changes where anybody can walk, except for a few things that stand against walls.

const Air := preload("res://scripts/world/detail/air.gd")
const Animals := preload("res://scripts/world/detail/animals.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Furnish := preload("res://scripts/world/detail/furnish.gd")
const Growth := preload("res://scripts/world/detail/growth.gd")
const Washing := preload("res://scripts/world/detail/washing.gd")
const Ground := preload("res://scripts/world/detail/ground.gd")
const Settings := preload("res://scripts/core/settings.gd")

## Where water is spilt in the courtyard: by the pots and round the pump. As in Ground.WET.
const COURT_WET: Array = [[3.5, 3.55, 0.75, 0.55], [3.75, -3.5, 0.7, 0.45], [0.75, -4.0, 0.45, 0.35]]

var stage: Node3D
var animals: Animals
var air: Air
var _seen: Array = []
var _wait := 0.0


func dress(world: Node3D) -> void:
	stage = world
	name = "Detail"
	world.add_child(self)
	_lay_ground()
	Fronts.build(self, stage)
	Furnish.furnish(self, stage)
	stage.washing = Washing.hang_anew(stage)
	Growth.grow(self, stage)
	animals = Animals.new()
	animals.settle(stage)
	air = Air.new()
	air.fill(stage)


## A few times a second is enough to see which month and which hour it is, and how fine the player
## wants the picture.
func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	animals.watcher = get_viewport().get_camera_3d()
	var now := [stage.august.visible, stage.season.look, Settings.picture]
	if now == _seen:
		return
	_seen = now
	var night: bool = now[1] in ["night", "night_home"]
	animals.suit(now[0], night)
	air.suit(not night and Settings.picture < Settings.LIGHTEST, now[1] in ["august", "night", "night_home"])
	for mark: Decal in find_children("*", "Decal", true, false):
		mark.visible = Settings.picture < Settings.LIGHTEST
	for small: String in ["Stones", "GrassOnWalls"]:
		(get_node(small) as Node3D).visible = Settings.picture < Settings.LIGHTEST
	# Every shadow means drawing a thing once more, and more than once in the sun.
	for part: GeometryInstance3D in get_tree().get_nodes_in_group(Craft.SMALL):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Settings.picture == Settings.LIGHTEST else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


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
	var floor_piece := Ground.floor_of(self, Vector3.ZERO, Vector2(9.1, 9.1), COURT_WET)
	var surface := floor_piece.get_node("ground") as MeshInstance3D
	stage.court_earth = surface.material_override.duplicate()
	stage.court_earth.set_shader_parameter("home_floor", true)
	surface.material_override = stage.court_earth
	stage.get_node("Town/street").free()
	Ground.street(self)
