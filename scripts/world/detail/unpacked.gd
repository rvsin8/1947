extends RefCounted
## October, in Masi's house. Each keepsake has a place of its own even
## if the other two things in the cloth change. Nothing else is packed.
const Packing := preload("res://scripts/story/packing.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Workroom := preload("res://scripts/world/detail/workroom.gd")

# In local coordinates of the courtyard. Leave the middle of the counter
# for the ledger, the rubbing and both hands when Kiran pours.
const PLACES := {
	"doll": [Vector3(5.270, 0.728, -28.68), Vector3(0, 32, 0)],
	"key": [Vector3(5.247, 0.731, -28.122), Vector3(-90, 48, 0)],
	"seeds": [Vector3(6.848, 0.721, -28.677), Vector3(0, -11, 0)],
	"papers": [Vector3(6.277, 0.724, -28.688), Vector3(0, -6, 0)],
	"pot": [Vector3(3.624, 0.008, -27.38), Vector3.ZERO],
	"blanket": [Workroom.COT + Vector3(0.014, 0.464, 0.528), Vector3(0, -5, 0)],
}


static func lay_out(parent: Node3D, carried: Array[String]) -> void:
	if carried.is_empty() or parent.has_node(^"Unpacked"):
		return
	var room := Node3D.new()
	room.name = "Unpacked"
	parent.add_child(room)
	for id in carried:
		var spec: Array = Packing.SHAPES[id]
		var obj := Packing.RagDoll.make() if id == "doll" else Packing.AssetFactory.create(spec[0], spec[1])
		obj.name = id
		obj.position = PLACES[id][0]
		obj.rotation_degrees = PLACES[id][1]
		room.add_child(obj)
		if id == "doll":
			_mat(obj)
		elif id == "seeds":
			_saucer(obj)


# The doll is the first customer. The child has made her a place from
# a scrap of the same red and gold as the shop in Lahore.
static func _mat(doll: Node3D) -> void:
	var k := Craft.new(74)
	k.steady = true
	var red := Color(0.32, 0.037, 0.024)
	var gold := Color(0.94, 0.52, 0.102)
	k.box("cloth", Vector3(0, -0.004, 0), Vector3(0.162, 0.007, 0.156), red)
	for side: int in [-1, 1]:
		for i in 9:
			var at := Vector3(i * 0.015 - 0.06, 0.0002, 0.069 * side)
			k.rod("yarn", at, at + Vector3(0.007, 0, -0.004 * side), 0.0015, gold)
			k.rod("yarn", Vector3(at.z, at.y, at.x), Vector3(at.z - 0.004 * side, 0, at.x + 0.007), 0.0015, gold)
	k.hang(doll, "PlaceAtTheShop")


# A single seed on the wet cotton. Sister keeps looking to see how it is
# getting on. The root still hooks round the old husk.
static func _saucer(seeds: Node3D) -> void:
	var k := Craft.new(75)
	k.steady = true
	Things.plate(k, 0.071, "matt", Color(0.69, 0.61, 0.47))
	k.ring("matt", Vector3.UP * 0.026, Vector3.UP, 0.07, 0.002, Things.INDIGO, 28)
	# Soft, overlapping tufts. The wet layer is darker where it touches the dish.
	for i in 9:
		var t := i * TAU / 9.0
		var fibre := Color(0.85, 0.81, 0.72) * k.rng.randf_range(0.9, 1.03)
		k.turned("matt", Craft.place(0.026 * cos(t), 0.006, 0.027 * sin(t)),
				[[0.0, 0.0], [0.029, 0.006], [0.033, 0.015], [0.023, 0.023],
				[0.0, k.rng.randf_range(0.026, 0.033)]], 10, fibre)
	k.lump("matt", Vector3(-0.013, 0.033, 0.006), Vector3(0.016, 0.009, 0.012), Things.DARK_WOOD)
	var tip := Vector3(-0.010, 0.115, -0.007)
	k.wire("matt", [Vector3(-0.016, 0.027, 0.004), Vector3(-0.004, 0.041, 0.006),
			Vector3(0.004, 0.065, 0.004), Vector3(0.003, 0.081, 0.003),
			Vector3(-0.003, 0.103, 0.0), tip], 0.0021, Color(0.37, 0.46, 0.082))
	for side: int in [-1, 1]:
		var leaf := Color(0.20, 0.33, 0.050) if side == -1 else Color(0.32, 0.42, 0.07)
		k.set_at(Craft.place(tip.x, tip.y, tip.z, Vector3(0, 15, side * 33 - 14)), func() -> void:
			k.turned("matt", Craft.place(0.018 * side, 0, 0, Vector3(0, 0, 90)),
					[[0.0, -0.021], [0.007, -0.012], [0.009, 0.001], [0.006, 0.013],
					[0.0, 0.021]], 12, leaf))
	var saucer := k.hang(seeds, "OneSeed")
	saucer.transform = seeds.transform.affine_inverse() * Craft.place(5.464, 0.721, -28.718)
