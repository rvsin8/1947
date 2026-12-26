extends "res://scripts/world/landmarks/durgiana.gd"
## Conjectural street outside the tank. +Z is the approach, not a surveyed bearing.
const Factory := preload("res://scripts/core/asset_factory.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Station := preload("res://scripts/world/rail/station_shapes.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const MOUTH := -21.0
const HALF := 6.0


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
	street.box("wall", Vector3(MOUTH, 1.7, start + 49.8), Vector3(12, 3.4, 0.4))
	Solid.box(self, Vector3(MOUTH, 1.7, start + 49.8), Vector3(12, 3.4, 0.4))
	street.hang(self, "StationRoad")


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
