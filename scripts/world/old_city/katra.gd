extends RefCounted
## Amritsar in brick, lime and carved wood. The ground, the arches, the three doors and everything that stops feet stay as
## east.gd has them; this is what they are made of, and what stands over them against the sky.
##
## The two cities should be told apart without a sign. Lahore's quarter is lime under blue and green paint. Here the brick is
## bare, trimmed with white, and the wood is dark and carved: the district's carvers are in the gazetteer (detail_carving),
## and so are lanes paved with brick on edge (detail_kucha). The one painted front is the blue house Sakina's line on the
## slate sends the child to look for. Which house stands where, and how high, is made up (crossing_at_amritsar).

const Craft := preload("res://scripts/world/detail/craft.gd")
const Mason := preload("res://scripts/world/old_city/mason.gd")
const Fabric := preload("res://scripts/world/old_city/fabric.gd")
const Settings := preload("res://scripts/core/settings.gd")
const AssetFactory := preload("res://scripts/core/asset_factory.gd")

const SHESHAM := Color(0.150, 0.078, 0.040)  # Oiled, not painted.
const MADDER := Color(0.225, 0.052, 0.030)
const INDIGO := Color(0.040, 0.092, 0.172)
const BRICK: Array = ["lahori", Color(1.06, 0.94, 0.88)]
const DARK_BRICK: Array = ["lahori", Color(0.84, 0.74, 0.72)]
const WHITE: Array = ["lahori_lime", Color(0.660, 0.590, 0.470)]
const EARTH_RED: Array = ["lahori_lime", Color(0.430, 0.235, 0.155)]
const STRAW: Array = ["lahori_lime", Color(0.600, 0.440, 0.240)]
const BLUE: Array = ["lahori_lime", Color(0.250, 0.375, 0.440)]
const LIME := Color(0.660, 0.590, 0.470)

const BELOW := -1.35  ## The ground beyond the sidings lies lower than the platform.
const ANNEX := 4.55  ## How high the wall at the end of the platform goes.


## The houses round the square, in place of the plain blocks that stood there. Their fronts keep to the old line.
static func rim(east: Node3D, cross: float) -> void:
	var near := Mason.new(6101)
	var far := Mason.new(6102)
	far.coarse = true
	# West: the square opens to the road, then three fronts, each a storey unlike the last.
	_house(near, Mason.face(Vector3(-16.0, 0, -2.25), 90), 5.3, 6.4, [3.35, 2.75], {"skin": BRICK, "paint": SHESHAM, "bay": "jharokha", "ground": "shop", "dye": MADDER * 1.5, "room": -1.1})
	_house(near, Mason.face(Vector3(-16.0, 0, -6.95), 90), 4.1, 6.0, [3.10, 2.60, 2.35], {"skin": WHITE, "paint": SHESHAM, "bay": "balcony", "ground": "door"})
	# East: where the platform ends, the body of the station's annex. Its louvred front is detail/arrival_windows.gd.
	near.set_at(Mason.face(Vector3(16.0, 0, 0.0), -90), func() -> void:
		near.storey(Mason.place(0, 0, 0), Vector3(10.4, ANNEX, 5.4), BRICK[0], BRICK[1]))
	_house(near, Mason.face(Vector3(16.0, 0, -6.80), -90), 4.0, 5.8, [3.05, 2.50], {"skin": WHITE, "paint": SHESHAM, "bay": "", "ground": "door"})
	near.hang(east, "RoundTheSquare")
	# Behind the lane on either hand, only seen over its roofs.
	for h: Array in [[-20.4, -12.4, 5.2, [3.3, 3.0, 2.6], BRICK, 90.0], [-20.8, -18.0, 5.8, [3.3, 2.8, 2.6, 2.3], DARK_BRICK, 90.0], [-20.2, -24.2, 5.6, [3.2, 2.9], EARTH_RED, 90.0], [-19.6, -30.6, 6.2, [3.3, 2.8, 2.5], WHITE, 90.0],
			[22.4, 2.5, 5.2, [3.4, 3.0, 2.6], STRAW, -90.0], [22.0, -3.1, 5.6, [3.5, 2.9, 2.7, 2.3], DARK_BRICK, -90.0],
			[20.2, -12.6, 5.4, [3.3, 2.7, 2.5], EARTH_RED, -90.0], [21.0, -18.6, 6.0, [3.4, 2.9], BRICK, -90.0], [20.4, -24.8, 5.4, [3.2, 2.8, 2.6, 2.2], BRICK, -90.0], [19.8, -31.0, 6.0, [3.1, 2.7], STRAW, -90.0]]:
		_far_house(far, Mason.face(Vector3(h[0], 0, h[1]), h[5]), h[2], 6.0, h[3], h[4], SHESHAM)
	# To the north the town goes on in two broken rows; to the south it stands beyond the rails, lower, with its back to them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1577
	_row(far, rng, -57.0, 52.0, -39.4, 0.0, [2, 4], func(_x: float) -> bool: return true)
	_row(far, rng, -64.0, 60.0, -52.0, 0.0, [3, 4], func(_x: float) -> bool: return rng.randf() > 0.12)
	_row(far, rng, -57.0, 52.0, 39.4, 180.0, [1, 3], func(x: float) -> bool: return absf(x - cross) > 13.5)
	var town := far.hang(east, "OtherStreets")
	for part: MeshInstance3D in town.get_children():
		if not String(part.name).begins_with("lahori"):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A row of houses wall to wall, none as wide or as high as its neighbour.
static func _row(kit: Mason, rng: RandomNumberGenerator, from: float, to: float, z: float, turn: float, storeys: Array, stands: Callable) -> void:
	var skins: Array = [BRICK, DARK_BRICK, WHITE, BRICK, EARTH_RED, STRAW, BRICK, WHITE]
	var x := from
	var before := 0
	while x < to:
		var wide := rng.randf_range(4.4, 8.6)
		var many := rng.randi_range(storeys[0], storeys[1])
		if many == before:
			many = storeys[0] + (many - int(storeys[0]) + 1) % (int(storeys[1]) - int(storeys[0]) + 1)
		before = many
		var floors: Array = []
		for f in many:
			floors.append(rng.randf_range(2.35, 2.75) if f > 0 else rng.randf_range(3.0, 3.6))
		if stands.call(x + wide * 0.5):
			_far_house(kit, Mason.face(Vector3(x + wide * 0.5, BELOW, z + rng.randf_range(-0.9, 0.9)), turn), wide - 0.06, rng.randf_range(6.6, 9.0), floors, skins[rng.randi() % skins.size()], [SHESHAM, MADDER, SHESHAM, INDIGO][rng.randi() % 4], rng)
		x += wide


## A front that the child can walk up to.
static func _house(kit: Mason, foot: Transform3D, wide: float, deep: float, floors: Array, look: Dictionary) -> void:
	var skin: Array = look["skin"]
	var paint: Color = look["paint"]
	var bare: bool = skin[0] == "lahori"
	kit.set_at(foot, func() -> void:
		var y := 0.0
		for f in floors.size():
			var tall: float = floors[f]
			kit.storey(Mason.place(0, y, 0), Vector3(wide, tall, deep), skin[0], skin[1])
			var bay: String = look["bay"] if f == 1 else ""
			if f == 0:
				_ground(kit, wide, tall, look)
			else:
				var across := maxi(2, roundi(wide / 1.55))
				for i in across:
					var x := (i + 0.5) / across * wide - wide * 0.5
					if bay != "" and absf(x) < {"jharokha": 1.0, "bukharcha": 1.65, "balcony": 0.2}[bay]:
						continue
					kit.flat_window(Vector2(x, y + tall * 0.50), Vector2(0.60, 1.08), paint, [Vector2(156, 0), Vector2(0, 150), Vector2(24, 162), Vector2(0, 0)][(i * 3 + f) % 4])
			if bay == "jharokha":
				kit.set_at(Mason.place(0, y + 0.55, 0), func() -> void: kit.jharokha(1.42, 1.50, paint, LIME * 0.94))
			elif bay == "bukharcha":
				kit.set_at(Mason.place(0, y + 0.22, 0), func() -> void: kit.bukharcha(Vector2(2.9, 1.86), 4, paint, [Vector2(0, 0), Vector2(150, 26), Vector2(70, 138), Vector2(0, 0)]))
			elif bay == "balcony":
				kit.set_at(Mason.place(0, y + 0.24, 0), func() -> void: kit.balcony(wide - 0.7, SHESHAM * 0.7, 0.60))
			kit.cornice(wide, y + tall - 0.07, true, 0.03 if f < floors.size() - 1 else 0.06, LIME if bare else Mason.CLAY)
			y += tall
		for s: float in [-1.0, 1.0]:
			kit.pilaster(s * (wide * 0.5 - 0.14), 0.02, y - 0.16, 0.26, "lahori_kept" if bare else "lahori", LIME if bare else Fabric.BARE, 0.05)
		kit.parapet(wide, y, 0.74, skin[0], skin[1])
		_roof(kit, wide, deep, y, skin, look.get("room", INF)))


## A shop with its board up and its cloth out, or a carved door in an arch of lime.
static func _ground(kit: Mason, wide: float, tall: float, look: Dictionary) -> void:
	var paint: Color = look["paint"]
	if look["ground"] == "shop":
		var r := Rect2(-minf(wide * 0.5 - 0.55, 1.5), 0.46, minf(wide - 1.1, 3.0), 1.90)
		kit.soft_box("dark", Mason.place(0, r.get_center().y, 0.006), Vector3(r.size.x, r.size.y, 0.02), {"edge": 0.0})
		kit.planks(Vector2(r.size.x, r.size.y), Vector3(0, r.position.y, 0.036), paint * 1.25)
		for s: float in [-1.0, 1.0]:
			kit.soft_box("painted", Mason.place(s * (r.size.x * 0.5 + 0.05), r.get_center().y, 0.05), Vector3(0.12, r.size.y + 0.1, 0.10), {"edge": 0.0, "grain": Vector3.UP, "color": SHESHAM})
		kit.soft_box("painted", Mason.place(0, r.end.y + 0.12, 0.06), Vector3(r.size.x + 0.36, 0.20, 0.13), {"edge": 0.0, "grain": Vector3.RIGHT, "color": SHESHAM * 1.2})
		kit.soft_box("stone", Mason.place(0, 0.22, 0.22), Vector3(r.size.x + 0.5, 0.44, 0.44), {"edge": 0.0, "color": Color(0.76, 0.68, 0.60)})
		kit.set_at(Mason.place(0, 0, 0.02), func() -> void: kit.awning(r.size.x + 0.3, tall - 0.24, 0.95, 0.40, look.get("dye", MADDER)))
	else:
		kit.arch_panel(0, 0.02, Vector2(1.62, 2.62), LIME, LIME, "lahori_kept")
		kit.soft_box("painted", Mason.place(0, 1.04, 0.055), Vector3(1.10, 2.04, 0.05), {"edge": 0.0, "grain": Vector3.UP, "color": paint})
		for s: float in [-1.0, 1.0]:
			for k in 3:
				kit.soft_box("painted", Mason.place(s * 0.27, 0.40 + k * 0.64, 0.088), Vector3(0.38, 0.48, 0.03), {"edge": 0.0, "grain": Vector3.UP, "color": paint * 1.35})
				kit.flower(Vector3(s * 0.27, 0.40 + k * 0.64, 0.106), 0.10, paint * 1.9)
		kit.soft_box("painted", Mason.place(0, 1.04, 0.095), Vector3(0.05, 2.0, 0.05), {"edge": 0.0, "grain": Vector3.UP, "color": paint * 0.8})
		kit.soft_box("stone", Mason.place(0, 0.05, 0.22), Vector3(1.7, 0.14, 0.46), {"edge": 0.0, "color": Color(0.76, 0.68, 0.60)})
		for s: float in [-1.0, 1.0]:
			if wide > 4.4:
				kit.flat_window(Vector2(s * (wide * 0.5 - 0.80), 1.62), Vector2(0.62, 1.02), paint, Vector2(0, 0) if s < 0.0 else Vector2(152, 0))


static func _roof(kit: Mason, wide: float, deep: float, y: float, skin: Array, room: float) -> void:
	kit.soft_box("earth", Mason.place(0, y - 0.03, -deep * 0.5), Vector3(wide - 0.3, 0.10, deep - 0.3), {"edge": 0.0, "skip": [Mason.BOTTOM]})
	for s: float in [-1.0, 1.0]:
		kit.set_at(Mason.place(s * wide * 0.5, 0, -deep * 0.5) * Mason.face(Vector3.ZERO, s * 90.0), func() -> void: kit.parapet(deep - 0.44, y, 0.74, skin[0], skin[1], 0.20, false))
	if room < 100.0:
		# Where somebody sleeps in the hot months: three walls, and a front of boards that lets the night through.
		kit.set_at(Mason.place(room, y, -deep * 0.55), func() -> void:
			kit.storey(Transform3D.IDENTITY, Vector3(2.5, 2.15, 2.4), skin[0], skin[1])
			for x: float in [-0.62, 0.62]:
				kit.flat_window(Vector2(x, 1.05), Vector2(0.58, 1.20), SHESHAM, Vector2(150, 0) if x < 0.0 else Vector2(0, 150), false)
			kit.cornice(2.5, 2.05, true, 0.05)
			kit.hood(2.7, 2.06, 0.55, SHESHAM, 0.16, false))


## A house over other roofs. It has what one can tell from there: storeys, openings, a bay, something on its roof.
## With `look` {"sides": true} its flanks have openings too; {"pick": n} settles what is on the roof; {"wood": colour} its bay.
static func _far_house(kit: Mason, foot: Transform3D, wide: float, deep: float, floors: Array, skin: Array, paint: Color, rng: RandomNumberGenerator = null, look := {}) -> void:
	var chance := rng if rng != null else kit.rng
	var bay := chance.randi_range(1, maxi(1, floors.size() - 1)) if floors.size() > 1 and chance.randf() < 0.55 else -1
	var pick := chance.randi() % 97
	if look.has("pick"):
		pick = look["pick"]
		bay = 1 if pick % 2 == 0 and floors.size() > 1 else -1
	var wood: Color = look.get("wood", SHESHAM)
	kit.set_at(foot, func() -> void:
		var y := 0.0
		for f in floors.size():
			var tall: float = floors[f]
			kit.storey(Mason.place(0, y, 0), Vector3(wide, tall, deep), skin[0], skin[1])
			var across := maxi(2, roundi(wide / 1.7))
			for i in across:
				var x := (i + 0.5) / across * wide - wide * 0.5
				if f == bay and absf(x) < 1.0:
					continue
				if (i * 7 + f * 3 + pick) % 9 == 0:
					continue  # A wall is not a sheet of stamps.
				var high := y + tall * 0.52
				_hole(kit, x, high, Vector2(0.62, 1.10), LIME)
				_leaves(kit, x, high, Vector2(0.62, 1.10), paint * 1.2, (i + f + pick) % 3)
			if f == bay:
				kit.soft_box("painted", Mason.place(0, y + 1.22, 0.27), Vector3(1.86, 1.78, 0.54), {"edge": 0.0, "color": paint, "skip": [Mason.BACK]})
				for i in 3:
					kit.soft_box("dark", Mason.place((i - 1) * 0.58, y + 1.42, 0.545), Vector3(0.44, 0.92, 0.02), {"edge": 0.0, "skip": [Mason.BACK]})
				kit.hood(2.2, y + 2.34, 0.80, wood * 1.2, 0.20, false)
			_course(kit, wide, y + tall - 0.05, LIME if skin[0] == "lahori" else Mason.CLAY)
			if look.get("sides", false):
				for side: Array in [[wide * 0.5, 90.0, deep], [-wide * 0.5, -90.0, deep], [0.0, 180.0, wide]]:
					var at := Mason.place(side[0], 0, -deep * 0.5 if side[1] != 180.0 else -deep) * Mason.face(Vector3.ZERO, side[1])
					kit.set_at(at, func() -> void:
						var span: float = side[2]
						for i in 3:
							if (i * 5 + f * 2 + pick + int(side[1])) % 3 != 0:
								_hole(kit, (i - 1) * span * 0.30, y + tall * 0.53, Vector2(0.60, 1.02), Mason.CLAY)
						_course(kit, span, y + tall - 0.05, Mason.CLAY))
			y += tall
		_parapet(kit, wide, y, skin, pick % 3 != 0)
		kit.soft_box("earth", Mason.place(0, y - 0.03, -deep * 0.5), Vector3(wide - 0.3, 0.10, deep - 0.3), {"edge": 0.0, "skip": [Mason.BOTTOM]})
		for s: float in [-1.0, 1.0]:
			kit.set_at(Mason.place(s * wide * 0.5, 0, -deep * 0.5) * Mason.face(Vector3.ZERO, s * 90.0), func() -> void: _parapet(kit, deep, y, skin, false))
		var top := pick % 5
		if top <= 1:  # A room at the head of the stair, never in the middle.
			kit.set_at(Mason.place(wide * (0.5 if pick % 2 == 0 else -0.5) * 0.52, y, -deep * 0.45), func() -> void:
				kit.storey(Transform3D.IDENTITY, Vector3(minf(2.3, wide * 0.42), 2.1, 2.2), skin[0], skin[1])
				kit.soft_box("dark", Mason.place(0.2, 0.92, 0.0), Vector3(0.66, 1.72, 0.03), {"edge": 0.0, "skip": [Mason.BACK]})
				_course(kit, minf(2.3, wide * 0.42), 2.06, LIME))
		elif top == 2:  # A little kiosk under a dome, for whoever goes up to watch the pigeons.
			kit.set_at(Mason.place(-wide * 0.5 + 1.1, y + 0.72, -1.05), func() -> void: _kiosk(kit, 0.86))
		elif top == 3:  # The day's washing, and quilts put out to air.
			kit.slack("rope", Vector3(-wide * 0.36, y + 1.75, -deep * 0.5), Vector3(wide * 0.36, y + 1.70, -deep * 0.42), 0.20, 0.012)
			for i in 4:
				kit.soft_box("cloth", Mason.place((i - 1.5) * wide * 0.17, y + 1.10, -deep * 0.46, Vector3(0, 4, 0)), Vector3(wide * 0.14, 1.02 + 0.12 * (i % 2), 0.02), {"edge": 0.0, "color": [MADDER * 1.4, LIME, INDIGO * 1.7, Color(0.50, 0.28, 0.07)][(i + pick) % 4]}))


# What a window, a shutter, a course and a parapet come to at fifty metres: a few flat pieces each.

static func _hole(kit: Mason, x: float, y: float, size: Vector2, trim: Color) -> void:
	var h := size * 0.5
	kit.quad("dark", Mason.place(x, y, 0.012), [Vector3(-h.x, -h.y, 0), Vector3(h.x, -h.y, 0), Vector3(h.x, h.y, 0), Vector3(-h.x, h.y, 0)])
	kit.soft_box("band", Mason.place(x, y + h.y + 0.07, 0.03), Vector3(size.x + 0.22, 0.13, 0.09), {"edge": 0.0, "color": trim, "skip": [Mason.BACK, Mason.LEFT, Mason.RIGHT]})


static func _leaves(kit: Mason, x: float, y: float, size: Vector2, paint: Color, how: int) -> void:
	var h := size * 0.5
	for s: float in [-1.0, 1.0]:
		var open: bool = how == 1 or (how == 2 and s > 0.0)
		var from := s * h.x
		var to := s * (h.x + h.x * 0.92) if open else 0.0
		var a := minf(from, to)
		var b := maxf(from, to)
		kit.quad("painted", Mason.place(x, y, 0.035), [Vector3(a, -h.y, 0), Vector3(b, -h.y, 0), Vector3(b, h.y, 0), Vector3(a, h.y, 0)], paint * (1.0 if s > 0.0 else 0.9))


static func _course(kit: Mason, wide: float, y: float, tint: Color) -> void:
	kit.soft_box("band", Mason.place(0, y, 0.05), Vector3(wide + 0.12, 0.12, 0.16), {"edge": 0.0, "color": tint, "skip": [Mason.BACK, Mason.LEFT, Mason.RIGHT]})


static func _parapet(kit: Mason, wide: float, y: float, skin: Array, pierced: bool) -> void:
	if pierced:
		kit.soft_box(skin[0], Mason.place(0, y + 0.09, -0.10), Vector3(wide, 0.18, 0.20), {"edge": 0.0, "color": skin[1], "skip": [Mason.BOTTOM]})
		var bays := maxi(2, roundi(wide / 2.0))
		for i in bays + 1:
			kit.soft_box(skin[0], Mason.place(clampf(-wide * 0.5 + wide * i / bays, -wide * 0.5 + 0.12, wide * 0.5 - 0.12), y + 0.38, -0.10), Vector3(0.24, 0.76, 0.20), {"edge": 0.0, "color": skin[1], "skip": [Mason.BOTTOM]})
		kit.quad("clay_grille", Mason.place(0, y, -0.10), [Vector3(-wide * 0.5, 0.17, 0), Vector3(wide * 0.5, 0.17, 0), Vector3(wide * 0.5, 0.70, 0), Vector3(-wide * 0.5, 0.70, 0)], Color(0.330, 0.165, 0.110))
		kit.soft_box("band", Mason.place(0, y + 0.73, -0.10), Vector3(wide + 0.04, 0.07, 0.24), {"edge": 0.0, "color": Mason.CLAY, "skip": [Mason.LEFT, Mason.RIGHT]})
	else:
		kit.soft_box(skin[0], Mason.place(0, y + 0.36, -0.10), Vector3(wide, 0.72, 0.20), {"edge": 0.0, "color": skin[1], "skip": [Mason.BOTTOM]})


## Four posts and a dome.
static func _kiosk(kit: Mason, half: float) -> void:
	kit.soft_box("lahori_kept", Mason.place(0, 0.06, 0), Vector3(half * 2.2, 0.14, half * 2.2), {"edge": 0.0, "color": LIME})
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			kit.soft_box("lahori_kept", Mason.place(a * half * 0.86, 0.86, b * half * 0.86), Vector3(0.17, 1.50, 0.17), {"edge": 0.0, "color": LIME * 0.94})
	kit.soft_box("band", Mason.place(0, 1.66, 0), Vector3(half * 2.55, 0.08, half * 2.55), {"edge": 0.0, "color": LIME})
	kit.rod("matt", Vector3(0, 1.70 + half * 1.40, 0), Vector3(0, 1.70 + half * 1.40 + 0.34, 0), 0.022, SHESHAM)
	var dome := []
	for level: Array in [[0.02, 1.02], [0.16, 0.94], [0.45, 0.78], [0.74, 0.54], [0.90, 0.28], [0.92, 0.10], [0.86, 0.0]]:
		var ring := []
		for i in 13:
			ring.append(Vector3(cos(TAU * i / 12.0) * half * level[0] * 1.16, 1.70 + level[1] * half * 1.42, -sin(TAU * i / 12.0) * half * level[0] * 1.16))
		dome.append(ring)
	kit.sheet("lahori_kept", dome, LIME * 0.96)


## Kinds of houses for the far town of Lahore, by the piece: every one of a kind takes a wash by where it stands.
static func pattern(k: int) -> Mason:
	var kit := Mason.new(6200 + k)
	kit.coarse = true
	var floors: Array = [[3.2, 2.6], [3.3, 2.7, 2.5], [3.4, 2.3], [3.2, 2.8, 2.6, 2.1]][k]
	var size: Vector2 = [Vector2(7.2, 6.8), Vector2(6.2, 7.4), Vector2(8.3, 6.0), Vector2(5.2, 6.4)][k]
	var skin: Array = [["lahori_far", Color.WHITE], ["lahori", Fabric.BARE], ["lahori_far", Color.WHITE], ["lahori_far", Color.WHITE]][k]
	_far_house(kit, Transform3D(Basis.IDENTITY, Vector3(0, 0, size.y * 0.5)), size.x, size.y, floors, skin, [Mason.BLUE, Mason.OXBLOOD, Mason.GREEN, Mason.TEAL][k], null, {"sides": true, "pick": [10, 7, 13, 5][k], "wood": Mason.TEAK})
	return kit


# ---------------------------------------------------------------- what the child stands among

## Over the wall between the square and the lane: a room above the great arch, and brick against the sky.
static func over_the_arches(kit: Mason) -> void:
	kit.set_at(Mason.place(0, 0, -8.0), func() -> void:
		for part: Array in [[-16.0, -3.35], [3.35, 16.0]]:
			var wide: float = part[1] - part[0]
			var mid: float = (part[0] + part[1]) * 0.5
			kit.set_at(Mason.place(mid, 0, 0), func() -> void:
				kit.cornice(wide, 4.38, true, 0.06, LIME)
				kit.parapet(wide, 4.52, 0.78, BRICK[0], BRICK[1]))
			for x: float in [part[0] + 0.2, part[1] - 0.2]:
				kit.pilaster(x, 1.02, 4.34, 0.30, "lahori_kept", LIME, 0.06)
		# The gatehouse. Whoever kept the lane slept over it, and saw both ways.
		kit.storey(Mason.place(0, 4.46, 0.16), Vector3(6.5, 2.75, 2.1), BRICK[0], BRICK[1])
		for s: float in [-1.0, 1.0]:
			kit.pilaster(s * 3.08, 4.50, 7.10, 0.28, "lahori_kept", LIME, 0.22)
			kit.set_at(Mason.place(0, 0, 0.16), func() -> void: kit.flat_window(Vector2(s * 2.30, 5.78), Vector2(0.62, 1.14), SHESHAM * 1.2, Vector2(154, 0) if s < 0.0 else Vector2(0, 150)))
		kit.set_at(Mason.place(0, 0, 0.16), func() -> void:
			kit.cornice(6.5, 4.50, true, 0.05, LIME)
			kit.cornice(6.5, 7.12, true, 0.08, LIME)
			kit.parapet(6.5, 7.24, 0.74, BRICK[0], BRICK[1]))
		kit.set_at(Mason.place(0, 4.74, 0.16), func() -> void: kit.bukharcha(Vector2(3.0, 1.90), 4, SHESHAM * 1.25, [Vector2(0, 150), Vector2(150, 24), Vector2(0, 0), Vector2(64, 140)], 0.56))
		for s: float in [-1.0, 1.0]:
			kit.set_at(Mason.place(s * 2.55, 7.98, -0.75), func() -> void: _kiosk(kit, 0.62)))
	# The same room from the lane behind.
	kit.set_at(Mason.face(Vector3(0, 0, -9.94), 180), func() -> void:
		kit.brackets(5.6, 4.46, 1.05, SHESHAM, 5)
		for x: float in [-2.1, -0.7, 0.7, 2.1]:
			kit.flat_window(Vector2(x, 5.78), Vector2(0.62, 1.14), SHESHAM * 1.2, Vector2(0, 150) if x < 0.0 else Vector2(152, 0))
		kit.cornice(6.5, 7.12, true, 0.08, LIME)
		kit.parapet(6.5, 7.24, 0.74, BRICK[0], BRICK[1]))
	kit.soft_box("earth", Mason.place(0, 7.18, -8.9), Vector3(6.2, 0.1, 1.9), {"edge": 0.0, "skip": [Mason.BOTTOM]})


## One of the fronts at the head of the lane, `wide` across, standing at z of its face.
static func lane_front(kit: Mason, i: int, x: float, tall: float, face_z: float) -> void:
	var skin: Array = [BRICK, EARTH_RED, BLUE][i]
	kit.set_at(Mason.place(x, 0, face_z), func() -> void:
		for s: float in [-1.0, 1.0]:
			kit.pilaster(s * 2.86, 0.02, tall - 0.14, 0.26, "lahori_kept" if i != 1 else "lahori", LIME if i != 1 else Fabric.BARE, 0.05)
		kit.cornice(6.0, tall - 0.06, true, 0.05, LIME)
		kit.parapet(6.0, tall + 0.05, 0.76, skin[0], skin[1])
		if i == 0:
			# A second floor stands back from the first: a terrace for whatever has to dry.
			kit.set_at(Mason.place(-0.4, tall, -1.6), func() -> void:
				kit.storey(Transform3D.IDENTITY, Vector3(4.6, 2.45, 3.6), WHITE[0], WHITE[1])
				for w: float in [-1.45, 0.0, 1.45]:
					kit.flat_window(Vector2(w, 1.26), Vector2(0.62, 1.16), SHESHAM * 1.2, Vector2(0, 156) if w < 0.0 else Vector2(150, 0))
				kit.cornice(4.6, 2.36, true, 0.05, LIME)
				kit.parapet(4.6, 2.46, 0.66, WHITE[0], WHITE[1])))


# ---------------------------------------------------------------- what is there already

## Gives brick and lime to every mud wall of the eastern chapter that nothing above has touched, house by house.
static func reskin(root: Node3D, but: Array = []) -> void:
	var washes: Array = [WHITE[1], STRAW[1], EARTH_RED[1], WHITE[1] * 0.92, STRAW[1] * 1.08]
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var kind := String(part.name).rstrip("0123456789")
		if not kind in ["wall", "parapet"] or not part.mesh is ArrayMesh or part.mesh.get_surface_count() != 1:
			continue
		if but.any(func(n: Node) -> bool: return n != null and n.is_ancestor_of(part)):
			continue
		var arrays := part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		if colors.size() != points.size():
			continue
		for i in points.size():
			var at := part.transform * points[i]
			var cell := Vector2i(floori(at.x / 7.0), floori(at.z / 7.0))
			var wash: Color = washes[posmod(cell.x * 5 + cell.y * 3, washes.size())] * (0.86 if kind == "parapet" else 1.0)
			colors[i] = Color(wash.r, wash.g, wash.b, 1.0)
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		part.mesh = mesh
		part.material_override = Fabric.of("lahori_lime")
