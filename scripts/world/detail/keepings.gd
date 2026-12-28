extends RefCounted
## Things with a reason to be there, from assets/meshes/props. What each one is for, and what it is
## based on, stands in assets/meshes/props/manifest.json. They are looked at and never used: no line,
## no prompt and nobody's way depends on them. Leave out the two calls in dress.gd and station.gd and
## they are gone.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")

const PLATFORM := 0.78
const WALL := 46.0

# [prop, place, turn in degrees (x, y, z), size of what stops feet or nothing].
## In the courtyard on every day.
const HOME: Array = [
	["school_bag", Vector3(4.49, 1.56, 1.10), Vector3(0, -90, 0), Vector3.ZERO],
	["writing_board", Vector3(4.365, 0.045, 0.16), Vector3(-15, -90, 0), Vector3.ZERO],
	["ink_and_pen", Vector3(4.13, 0.045, 0.40), Vector3(0, -62, 0), Vector3.ZERO],
	["hand_fan", Vector3(4.49, 1.70, -2.72), Vector3(0, -90, 0), Vector3.ZERO],
	["low_stool", Vector3(-3.02, 0.045, -3.08), Vector3(0, 14, 0), Vector3(0.42, 0.27, 0.42)],
]
## Only while the house is lived in: it is packed on the morning of 13 August.
const EVERYDAY: Array = [
	["tiffin", Vector3(1.03, 0.04, -4.24), Vector3(0, 24, 0), Vector3.ZERO],
]
## On 14 August, on the bedding on the trunk by the door. On the ground it would stand in the child's way.
const AUGUST: Array = [
	["rolled_dhurrie", Vector3(-3.55, 0.808, 1.72), Vector3(0, 96, 0), Vector3.ZERO],
]
## The rack hangs across from the family's carriage. Its third hook is empty.
const RACK := Vector3(-13.56, PLATFORM + 1.62, WALL + 0.012)
const STATION: Array = [
	["lamp_rack", RACK, Vector3.ZERO, Vector3.ZERO],
	["tail_lamp", RACK + Vector3(-0.38, 0.158, 0.103), Vector3(0, 4, 0), Vector3.ZERO],
	["tail_lamp", RACK + Vector3(0.0, 0.158, 0.103), Vector3(0, -7, 0), Vector3.ZERO],
	["handbell", Vector3(-10.10, PLATFORM + 1.20, WALL + 0.012), Vector3.ZERO, Vector3.ZERO],
	["fire_buckets", Vector3(-6.75, PLATFORM, WALL + 0.32), Vector3.ZERO, Vector3(1.10, 0.95, 0.40)],
	["water_bucket", Vector3(-6.66, PLATFORM, WALL + 0.86), Vector3(0, -58, 0), Vector3(0.32, 0.28, 0.32)],
	["parcel_crate", Vector3(-10.90, PLATFORM, 50.66), Vector3(0, 206, 0), Vector3(0.72, 0.45, 0.48)],
]


static func at_home(parent: Node3D, stage: Node3D) -> void:
	_set_out(parent, "Keepings", HOME)
	_set_out(stage.everyday, "EverydayKeepings", EVERYDAY)
	_set_out(stage.august, "AugustKeepings", AUGUST)


static func on_the_platform(station: Node3D) -> void:
	_set_out(station, "PlatformKeepings", STATION)


static func _set_out(parent: Node3D, title: String, things: Array) -> void:
	var group := Node3D.new()
	group.name = title
	parent.add_child(group)
	for thing: Array in things:
		var made := AssetFactory.create("props/" + thing[0])
		made.name = String(thing[0]).to_pascal_case()
		made.position = thing[1]
		made.rotation_degrees = thing[2]
		for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
			# As Craft.hang does: OpenGL and the lightest picture are spared the shadows of small things.
			if part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				part.add_to_group(Craft.SMALL)
			if Settings.on_opengl():
				part.layers = Settings.TRIFLES
		group.add_child(made, true)
		var size: Vector3 = thing[3]
		if size != Vector3.ZERO:
			Solid.box(group, thing[1] + Vector3(0, size.y * 0.5, 0), size, deg_to_rad(thing[2].y), Solid.Layer.EDGE)
