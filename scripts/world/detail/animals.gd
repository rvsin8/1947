extends Node3D
## The animals of the lanes: bullocks by the carts, a dog asleep in the shade, hens, a goat, sparrows that
## fly up when somebody comes near, pigeons and a crow on the walls, and kites - the birds - in the sky.
## They only live in the picture and take no part in the story; nobody can walk through the large ones.

const Looks := preload("res://scripts/world/detail/looks.gd")
const Solid := preload("res://scripts/world/solid.gd")

const MESHES := "res://assets/meshes/animals/"
const LANE := -0.10
# What the head turns about, for each mesh, and how restless it is.
const NATURE := {
	"bullock_standing": [Vector3(0.50, 1.12, 0), 0.35], "bullock_eating": [Vector3(0.46, 1.10, 0), 0.55], "bullock_lying": [Vector3(0.50, 0.52, 0), 0.30],
	"goat": [Vector3(0.24, 0.55, 0), 0.8], "dog": [Vector3(0.1, 0.1, 0.17), 0.05], "hen": [Vector3(0.09, 0.24, 0), 1.0], "hen_pecking": [Vector3(0.08, 0.22, 0), 1.0],
	"sparrow": [Vector3(0.025, 0.058, 0), 1.0], "pigeon": [Vector3(0.055, 0.13, 0), 0.8], "crow": [Vector3(0.075, 0.17, 0), 0.9], "kite": [Vector3.ZERO, 0.0],
}
# [animal, place, turn in degrees, size]
const STANDING: Array = [
	["bullock_eating", Vector3(25.25, LANE, -20.62), -141.0, 1.0], ["bullock_lying", Vector3(25.45, LANE, -18.35), -172.0, 0.97], ["bullock_standing", Vector3(25.35, LANE, -15.35), 128.0, 1.03],
	["bullock_lying", Vector3(22.4, LANE, -11.4), 20.0, 1.0],
	["hen", Vector3(18.75, LANE, -22.95), 160.0, 1.0], ["hen_pecking", Vector3(18.35, LANE, -22.70), 60.0, 0.94], ["goat", Vector3(19.35, LANE, -14.15), -40.0, 1.0],
	["pigeon", Vector3(-4.70, 2.75, -2.62), 200.0, 1.0], ["pigeon", Vector3(-4.73, 2.75, -2.30), 20.0, 0.96], ["pigeon", Vector3(-4.70, 2.75, -0.62), 165.0, 1.0],
	["pigeon", Vector3(-3.05, 3.42, -13.98), -100.0, 1.0], ["pigeon", Vector3(0.75, 3.62, -14.45), -80.0, 1.0], ["crow", Vector3(4.72, 3.66, -2.75), 170.0, 1.0],
	["crow", Vector3(-8.12, 2.96, -12.6), 10.0, 0.96],
]
# By day in July only: in August the lanes have emptied.
const IN_JULY: Array = [
	["dog", Vector3(-8.32, LANE + 0.01, -2.66), 24.0, 1.12],
	["hen", Vector3(-7.35, LANE, -5.75), -30.0, 1.0], ["hen_pecking", Vector3(-7.05, LANE, -6.05), 140.0, 1.0], ["hen_pecking", Vector3(-7.42, LANE, -6.42), 60.0, 0.9],
	["goat", Vector3(-7.30, LANE, -12.55), -62.0, 1.0],
]
## How much room the large ones take up on the ground: [length, height, width].
const ROOM := {
	"bullock_standing": Vector3(1.9, 1.3, 0.6), "bullock_eating": Vector3(2.0, 1.3, 0.6), "bullock_lying": Vector3(1.8, 0.9, 0.8),
	"goat": Vector3(0.8, 0.7, 0.28), "dog": Vector3(0.85, 0.25, 0.45),
}
## Sparrows pecking at crumbs: [middle of the flock, how far apart, the wall they fly up to, how many]
const FLOCKS: Array = [
	[Vector3(1.0, 0.03, -3.35), 0.5, Vector3(0.6, 4.02, -4.62), 6], [Vector3(6.75, LANE + 0.01, -11.45), 0.35, Vector3(6.2, 3.25, -10.1), 4], [Vector3(-6.75, LANE + 0.01, -7.6), 0.45, Vector3(-8.0, 3.62, -7.9), 5],
	[Vector3(22.7, LANE + 0.02, -19.9), 0.6, Vector3(22.4, 1.15, -21.6), 5],
]
const SHY := 2.1  ## They let nobody come closer than this.
const KITES: Array = [[Vector3(-4.0, 26.0, -46.0), 17.0, 0.0, 1.0], [Vector3(6.0, 31.0, -58.0), 23.0, 2.1, -1.0], [Vector3(24.0, 24.0, -40.0), 13.0, 4.0, 1.0]]

## Whoever the sparrows are shy of; the player, once there is one.
var watcher: Node3D
var _july: Node3D
var _sparrows: Array[Dictionary] = []
var _kites: Array[Node3D] = []
var _t := 0.0

static var _shapes: Dictionary = {}


func settle(stage: Node3D) -> void:
	name = "Animals"
	_july = Node3D.new()
	_july.name = "InJuly"
	add_child(_july)
	for a: Array in STANDING:
		_put(self, a[0], a[1], a[2], a[3])
		_solid(self, a)
	for a: Array in IN_JULY:
		_put(_july, a[0], a[1], a[2], a[3])
		# With the rest of July, which stops being solid when its month is over.
		_solid(stage.lane.july, a)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for flock: Array in FLOCKS:
		for i in int(flock[3]):
			var home: Vector3 = flock[0] + Vector3(rng.randfn(), 0, rng.randfn()) * float(flock[1])
			var bird := _put(self, "sparrow", home, rng.randf() * 360.0, rng.randf_range(0.95, 1.1))
			var up: Vector3 = flock[2] + Vector3(rng.randf_range(-0.5, 0.5) if absf((flock[2] as Vector3).x - home.x) < 1.3 else 0.0, 0.0, 0.0 if absf((flock[2] as Vector3).x - home.x) < 1.3 else rng.randf_range(-0.6, 0.6))
			_sparrows.append({"bird": bird, "home": home, "up": up, "way": 0.0, "wants": 0.0, "wait": rng.randf() * 3.0, "hop": 1.0, "from": home, "to": home, "fear": SHY * rng.randf_range(0.85, 1.25)})
	for k: Array in KITES:
		var kite := _put(self, "kite", k[0], 0.0, 1.0)
		_kites.append(kite)
	stage.add_child(self)


static func _solid(parent: Node3D, a: Array) -> void:
	if ROOM.has(a[0]):
		var room: Vector3 = ROOM[a[0]]
		Solid.box(parent, a[1] + Vector3(0, room.y * 0.5, 0), room, deg_to_rad(a[2]), Solid.Layer.EDGE)


func _put(parent: Node3D, kind: String, at: Vector3, turn_deg: float, size: float) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.name = kind.to_pascal_case()
	one.mesh = _shape(kind)
	one.material_override = Looks.of("wings" if kind == "kite" else "beast")
	one.position = at
	one.rotation_degrees.y = turn_deg
	one.scale = Vector3.ONE * size
	parent.add_child(one, true)
	var small: float = {"hen": 0.22, "hen_pecking": 0.22, "sparrow": 0.07, "pigeon": 0.15, "crow": 0.2, "dog": 0.4, "goat": 0.45}.get(kind, 1.0)
	one.set_instance_shader_parameter("nature", Color(small, fposmod(at.x * 0.37 + at.z * 0.73, 1.0), NATURE[kind][1], 1.0 + 0.10 * sin(at.x * 9.0)))
	one.set_instance_shader_parameter("neck", NATURE[kind][0])
	if kind in ["sparrow", "kite"]:
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind == "sparrow":
		one.visibility_range_end = 22.0
	return one


## The one mesh in a .glb.
static func _shape(kind: String) -> Mesh:
	if not _shapes.has(kind):
		var scene := (load(MESHES + kind + ".glb") as PackedScene).instantiate()
		_shapes[kind] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	return _shapes[kind]


## `august` empties the lanes; by `night` the birds are gone.
func suit(august: bool, night: bool) -> void:
	_july.visible = not august
	for s in _sparrows:
		(s["bird"] as Node3D).visible = not night
	for kite in _kites:
		kite.visible = not night
	for bird in get_children():
		if String(bird.name).begins_with("Pigeon") or String(bird.name).begins_with("Crow"):
			(bird as Node3D).visible = not night


func _process(delta: float) -> void:
	_t += delta
	for i in _kites.size():
		var k: Array = KITES[i]
		var turn: float = _t * 0.16 * float(k[3]) * (17.0 / float(k[1])) + float(k[2])
		var at: Vector3 = k[0] + Vector3(cos(turn), 0.10 * sin(turn * 0.7), sin(turn)) * float(k[1])
		var ahead := Vector3(-sin(turn), 0, cos(turn)) * float(k[3])
		# Leaning into the turn.
		_kites[i].transform = Transform3D(Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)) * Basis(Vector3.RIGHT, -0.38 * float(k[3])), at)
	if _sparrows.is_empty() or not (_sparrows[0]["bird"] as Node3D).visible:
		return
	var near := watcher.global_position if is_instance_valid(watcher) else Vector3(0, -100, 0)
	for s in _sparrows:
		_sparrow(s, near, delta)


## Sparrows hop about, fly up to the wall when somebody comes, and are down again a while after.
func _sparrow(s: Dictionary, near: Vector3, delta: float) -> void:
	var bird: MeshInstance3D = s["bird"]
	var close: float = (near * Vector3(1, 0, 1)).distance_to((s["home"] as Vector3) * Vector3(1, 0, 1))
	if close < float(s["fear"]) and s["wants"] == 0.0:
		s["wants"] = 1.0
		s["from"] = bird.position
	elif close > float(s["fear"]) + 2.2 and s["wants"] == 1.0 and s["way"] >= 1.0:
		s["wants"] = 0.0
		s["from"] = s["home"]
		s["wait"] = randf() * 2.5
	if s["way"] != s["wants"]:
		if s["wants"] == 0.0 and float(s["wait"]) > 0.0:
			s["wait"] = float(s["wait"]) - delta
			return
		var way := move_toward(float(s["way"]), float(s["wants"]), delta * 0.95)
		s["way"] = way
		var low: Vector3 = s["from"]
		var high: Vector3 = s["up"]
		var u := smoothstep(0.0, 1.0, way)
		var before := bird.position
		bird.position = low.lerp(high, u) + Vector3(0, 0.55 * sin(PI * way), 0)
		var ahead := bird.position - before
		if Vector2(ahead.x, ahead.z).length() > 0.0005:
			bird.rotation = Vector3(0, atan2(-ahead.z, ahead.x), clampf(atan2(ahead.y, Vector2(ahead.x, ahead.z).length()), -0.6, 0.9) * sin(PI * way))
		bird.set_instance_shader_parameter("flap", 1.0 if way > 0.0 and way < 1.0 else 0.0)
		return
	if s["wants"] == 1.0:
		return
	# On the ground: a pause, a hop.
	if float(s["hop"]) >= 1.0:
		s["wait"] = float(s["wait"]) - delta
		if float(s["wait"]) <= 0.0:
			s["wait"] = randf_range(0.25, 2.2)
			s["hop"] = 0.0
			s["from"] = bird.position
			var home: Vector3 = s["home"]
			var next := bird.position + Vector3(randf_range(-0.11, 0.11), 0, randf_range(-0.11, 0.11)) + (home - bird.position) * 0.12
			s["to"] = Vector3(next.x, home.y, next.z)
			var ahead: Vector3 = s["to"] - bird.position
			bird.rotation = Vector3(0, atan2(-ahead.z, ahead.x), 0)
		return
	s["hop"] = minf(float(s["hop"]) + delta * 6.0, 1.0)
	bird.position = (s["from"] as Vector3).lerp(s["to"], s["hop"]) + Vector3(0, 0.03 * sin(PI * float(s["hop"])), 0)
	if s["hop"] >= 1.0:
		s["from"] = bird.position
