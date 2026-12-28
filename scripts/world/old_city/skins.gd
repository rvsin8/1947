extends RefCounted
## Puts brick and lime in the place of mud on houses and walls that lane.gd, lahore_stage.gd and
## station.gd have already built: the same size, on the same spot, with the same doors and windows in it.
## What the child bumps into is not touched. Rounded mud shoulders, beam ends and reed eaves go; brick
## courses, copings and clay grilles come.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Mason := preload("res://scripts/world/old_city/mason.gd")
const Fabric := preload("res://scripts/world/old_city/fabric.gd")

## The parts of a plain house or wall that this takes the place of.
const OLD: Array[String] = ["wall", "parapet", "beam", "twig", "band"]


## The front of side `side` of a house `size` large standing at `at`: its bottom middle, looking at it.
static func front(at: Transform3D, size: Vector3, side: int) -> Transform3D:
	return AssetFactory._side(at * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)), size, side) * Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.5, 0))


static func strip(piece: Node3D, parts: Array[String] = OLD) -> void:
	for part: Node in piece.get_children():
		if part is MeshInstance3D and String(part.name) in parts:
			piece.remove_child(part)
			part.free()


## A plain house anew, into `kit`. `faces`: {side: [kind, wash]}, with -1 for the sides not named.
## `look`: "holes" {side: [Rect2 measured from the bottom middle of that side]}, more openings than it had;
## "top" "grilles", "solid" or "none"; "mumti" to keep the room at the head of the stair; "eave" how rich
## the cornice is on the sides in "seen".
static func house(kit: Mason, piece: Node3D, at: Transform3D, faces: Dictionary, look := {}) -> void:
	var p: Dictionary = piece.get_meta("made_of")[1]
	var size: Vector3 = p.get("size", Vector3(6.0, 3.4, 6.0))
	var openings: Dictionary = p.get("openings", {Mason.FRONT: [["door", 0.8], ["window", -1.4]]})
	var seen: Array = look.get("seen", [Mason.FRONT, Mason.BACK, Mason.RIGHT, Mason.LEFT])
	var middle := at * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0))
	strip(piece)
	for side: int in [Mason.FRONT, Mason.BACK, Mason.RIGHT, Mason.LEFT]:
		var skin: Array = faces.get(side, faces.get(-1, ["lahori", Fabric.BARE]))
		var holes: Array = openings.get(side, []).map(func(o: Array) -> Rect2: return AssetFactory._opening_rect(o, size.y))
		for extra: Rect2 in look.get("holes", {}).get(side, []):
			holes.append(Rect2(extra.position - Vector2(0, size.y * 0.5), extra.size))
		kit.soft_box(skin[0], middle, size, {"edge": 0.0 if kit.coarse else 0.02, "cell": 0.7, "holes": {side: holes},
				"skip": [0, 1, 2, 3, 4, 5].filter(func(s: int) -> bool: return s != side), "color": skin[1]})
	var top: String = look.get("top", "solid")
	var tall: float = p.get("parapet", 0.75)
	for side: int in [Mason.FRONT, Mason.BACK, Mason.RIGHT, Mason.LEFT]:
		var wide := size.x if side in [Mason.FRONT, Mason.BACK] else size.z
		var skin: Array = faces.get(side, faces.get(-1, ["lahori", Fabric.BARE]))
		kit.set_at(front(at, size, side), func() -> void:
			if side in seen:
				kit.cornice(wide, size.y - 0.10, look.get("rich", true))
			if top != "none":
				kit.parapet(wide - (0.0 if side in [Mason.FRONT, Mason.BACK] else 0.40), size.y, tall - 0.06, skin[0], skin[1], look.get("thick", 0.22), top == "grilles" and side in seen, -0.01))
	if look.get("mumti", false) and p.has("mumti"):
		_mumti(kit, at * Transform3D(Basis.IDENTITY, Vector3(p["mumti"].x, size.y, p["mumti"].y)), faces.get(-1, ["lahori_lime", Fabric.LIME]))


## The room at the head of the roof stair, as big as asset_factory.gd makes it: its door leaf stays.
static func _mumti(kit: Mason, at: Transform3D, skin: Array) -> void:
	var size := Vector3(1.75, 2.15, 1.75)
	var front_at := at * Transform3D(Basis.IDENTITY, Vector3(0, 0, size.z * 0.5))
	kit.storey(front_at, size, skin[0], skin[1], [Rect2(-0.40, 0.0, 0.80, 1.72)])
	for side in 4:
		kit.set_at(front(at, size, side), func() -> void:
			kit.cornice(size.x, size.y - 0.09, false)
			kit.coping(-size.x * 0.5 - 0.05, size.x * 0.5 + 0.05, size.y + 0.07, 0.20, -0.08))


## A wall anew, into `kit`: `face` towards the street (its +z), `behind` on the other side. The walls of the
## yard are `narrow` at the top: their shoulders were round, and a square one would shorten the sun there.
static func wall(kit: Mason, piece: Node3D, at: Transform3D, face: Array, behind: Array, coped := true, narrow := false) -> void:
	var p: Dictionary = piece.get_meta("made_of")[1]
	var size: Vector3 = p.get("size", Vector3(9.0, 3.4, 0.5))
	if narrow:
		size.y -= 0.07
	var holes: Array = p.get("openings", []).map(func(o: Array) -> Rect2: return AssetFactory._opening_rect(o, size.y))
	strip(piece)
	_wall_box(kit, at, size, p, holes, face, behind)
	if coped:
		kit.set_at(at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), func() -> void:
			kit.coping(-size.x * 0.5 - 0.02, size.x * 0.5 + 0.02, size.y + (0.030 if narrow else -0.005), size.z + (-0.18 if narrow else 0.09)))


static func _wall_box(kit: Mason, at: Transform3D, size: Vector3, p: Dictionary, holes: Array, face: Array, behind: Array) -> void:
	var middle := at * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0))
	var through := []
	var openings: Array = p.get("openings", [])
	for i in openings.size():
		if openings[i][0] in ["way", "shop"]:
			through.append(Rect2(-holes[i].end.x, holes[i].position.y, holes[i].size.x, holes[i].size.y))
	var look := {"edge": 0.0 if kit.coarse else 0.02, "cell": 0.55, "shift": p.get("shift", Vector2.ZERO)}
	kit.soft_box(face[0], middle, size, look.merged({"holes": {Mason.FRONT: holes}, "skip": [Mason.BACK, Mason.BOTTOM], "color": face[1]}))
	kit.soft_box(behind[0], middle, size, look.merged({"holes": {Mason.BACK: through}, "skip": [Mason.FRONT, Mason.RIGHT, Mason.LEFT, Mason.TOP, Mason.BOTTOM], "color": behind[1]}))
