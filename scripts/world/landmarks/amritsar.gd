extends "res://scripts/world/landmarks/durgiana.gd"
## Conjectural street outside the tank. +Z is the approach, not a surveyed bearing.
const Rim := preload("res://scripts/world/landmarks/tank_rim.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Station := preload("res://scripts/world/rail/station_shapes.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const MOUTH := -21.0
const HALF := 6.0

# Macfarquhar, Amritsar District, p. 243 attests municipal lighting.
# Positions and fittings on this compressed street are interpretive.
var from_bridge := false
var lamps: Array[OmniLight3D] = []
var glass := StandardMaterial3D.new()


func _street_lights(street: Craft) -> void:
	glass.albedo_color = Color("e0ceb1")
	glass.emission = Color("ffce82")
	var last := Vector3.ZERO
	for z in [77, 96, 115]:
		var foot := Vector3(-25.85, 0, z)
		var head := foot + Vector3.UP * 5.6
		street.pole("beam", [foot, head], [0.105, 0.069], 10, Color("ad9072"))
		Solid.post(self, foot, 0.12, 5.6)
		street.rod("rust", head - Vector3.RIGHT * 0.46, head + Vector3.RIGHT * 0.46, 0.034)
		for side in [-1, 1]:
			var pin := Vector3(side * 0.34, 0.08, 0)
			street.lump("matt", head + pin, Vector3(0.12, 0.16, 0.12), Color("dfd8bf"))
			if last != Vector3.ZERO:
				street.slack("matt", last + pin, head + pin, 0.55, 0.012, Color("39322f"))
		last = head
		var arm := head - Vector3.UP * 0.84
		var hood := arm + Vector3.RIGHT * 1.48
		street.rod("rust", arm, hood, 0.038)
		street.rod("rust", arm - Vector3.UP * 0.63, hood - Vector3.RIGHT * 0.3, 0.022)
		street.pole(
			"rust",
			[hood, hood - Vector3.UP * 0.18, hood - Vector3.UP * 0.33],
			[0.046, 0.085, 0.33],
			16,
			Color("4c544c")
		)
		var bulb := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.105
		sphere.height = 0.27
		sphere.radial_segments = 12
		sphere.rings = 6
		bulb.mesh = sphere
		bulb.material_override = glass
		bulb.position = hood - Vector3.UP * 0.36
		add_child(bulb)
		var lamp := OmniLight3D.new()
		lamp.position = bulb.position - Vector3.UP * 0.18
		lamp.light_color = Color("ffcb86")
		lamp.omni_range = 8.8
		lamp.light_size = 0.12
		lamp.shadow_enabled = false
		lamps.append(lamp)
		add_child(lamp)
	light_street(0)


func light_street(amount: float) -> void:
	glass.emission_enabled = amount > 0
	glass.emission_energy_multiplier = amount * 3.0
	for lamp in lamps:
		lamp.visible = amount > 0
		lamp.light_energy = amount * 4.0


func _ready() -> void:
	super()
	var street := Craft.new(1947)
	var start := BANK + 8
	street.box(
		"earth",
		Vector3(MOUTH, -0.16, start + 25),
		Vector3(24, 0.3, 50),
		Color("ded1b7"),
		Vector3.ZERO,
		0
	)
	Solid.box(self, Vector3(MOUTH, -0.15, start + 25), Vector3(24, 0.3, 50))
	for side in [-1, 1]:
		var x: float = MOUTH + side * 10
		for lot in [
			[4, 8, 4.2], [13, 10, 6.6], [22, 8, 4.1], [30, 8, 5.8], [39, 10, 4.6], [47, 6, 3.8]
		]:
			var size := Vector3(lot[1], lot[2], 8)
			var plan := [["door", 0.68], ["window", -1.5]]
			if lot[2] > 5:
				plan.append(["window", -1.5, 3.0])
				plan.append(["window", 1.3, 3.0])
			var house := Factory.create(
				"house", {"size": size, "openings": {0: plan}, "near": true}
			)
			house.position = Vector3(x, 0, start + lot[0])
			house.rotation.y = -side * PI / 2
			add_child(house)
			Solid.box(self, house.position + Vector3.UP * size.y / 2, size, house.rotation.y)
	for z in [79, 94, 117]:
		var tree := Factory.create("tree", {"tall": 8.6, "spread": 3.7, "seed": z})
		tree.position = Vector3(-16.6, 0, z)
		add_child(tree)
		Solid.post(self, tree.position, 0.33, 4)
	street.set_at(Craft.place(-25.3, 0, 88, Vector3(0, 90, 0)), func(): Station.stall(street))
	street.set_at(Craft.place(-25.3, 0.81, 88), func(): Things.pot(street))
	Solid.box(self, Vector3(-25.3, 0.55, 88), Vector3(1.3, 1.1, 2.4))
	street.set_at(Craft.place(-16, 0, 103), func(): Things.bicycle(street))
	Solid.box(self, Vector3(-16, 0.6, 103), Vector3(1.7, 1.2, 0.5))
	if not from_bridge:
		street.box("wall", Vector3(MOUTH, 1.7, start + 49.8), Vector3(12, 3.4, 0.4))
		Solid.box(self, Vector3(MOUTH, 1.7, start + 49.8), Vector3(12, 3.4, 0.4))
	_street_lights(street)
	street.hang(self, "StationRoad")
	var town := Rim.new()
	add_child(town)
	town.build(WIDTH,LENGTH)
	if evening:
		light_street(.24)


func bank_edge(side: int) -> void:
	if side < 0:
		super(side)
		return
	var extent := WIDTH / 2 + 8
	for direction in [-1, 1]:
		var edge: float = MOUTH + HALF * direction
		var end: float = extent * direction
		Solid.box(
			self,
			Vector3((edge + end) / 2, 0.6, BANK + 8),
			Vector3(absf(end - edge), 1.2, 0.2),
			0,
			Solid.Layer.EDGE
		)
