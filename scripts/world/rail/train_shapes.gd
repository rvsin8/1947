extends RefCounted
## The third-class coaches. Everything lies along X, the top of the
## rails at Y zero and the platform towards negative Z.

const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const StationShapes := preload("res://scripts/world/rail/station_shapes.gd")

const PAINT := Color(0.245, 0.070, 0.038)  ## The carriages: a dull red-brown.
const LINE := Color(0.62, 0.52, 0.30)
const WOOD := Color(0.36, 0.215, 0.110)

const LONG := 13.4  ## One carriage,
const PITCH := 14.15  ## and from the middle of one to the middle of the next.
const HALF := 1.45
const FLOOR := 0.86
const EAVES := 3.16
const DOORS: Array[float] = [-4.4, 4.4]
const DOOR_HALF := 0.46
const DOOR_TALL := 1.96
const WINDOWS: Array[float] = [-5.85, -2.95, -1.77, -0.59, 0.59, 1.77, 2.95, 5.85]
const WINDOW := Vector2(0.80, 0.76)
const SILL := 0.96
const BENCHES: Array[float] = [-3.55, -1.18, 1.18, 3.55]


## One carriage, its middle at x 0. The doors on the platform's side stand open.
static func coach(kit: Craft, rolling := false) -> void:
	kit.box("iron", Vector3(0, FLOOR - 0.17, 0), Vector3(LONG, 0.24, 2.1))
	kit.soft_box("timber", kit.place(0, FLOOR - 0.03, 0), Vector3(LONG, 0.06, HALF * 2.0), {"edge": 0.0, "grain": Vector3.RIGHT, "color": Color(0.92, 0.86, 0.80)})
	for s: float in [-1.0, 1.0]:
		_side(kit, s)
		_end(kit, s)
		# A step along the whole side, for those who find no room inside.
		kit.box("timber", Vector3(0, FLOOR - 0.42, s * (HALF + 0.12)), Vector3(LONG - 0.8, 0.045, 0.24), Color(0.75, 0.70, 0.66))
		for x: float in [-5.4, -1.8, 1.8, 5.4]:
			kit.box("iron", Vector3(x, FLOOR - 0.30, s * (HALF + 0.02)), Vector3(0.05, 0.26, 0.12))
		for bogie: float in [-4.7, 4.7]:
			for x: float in [-0.92, 0.92]:
				if not rolling:
					StationShapes.wheel(kit, Vector3(bogie + x, 0.42, s * StationShapes.CENTRE), 0.42, false)
				kit.box("iron", Vector3(bogie + x, 0.46, s * 1.03), Vector3(0.26, 0.30, 0.13))
			kit.box("iron", Vector3(bogie, 0.55, s * 1.02), Vector3(2.5, 0.13, 0.08))
		kit.rod("metal", Vector3(s * LONG * 0.5, 0.98, -0.62), Vector3(s * (PITCH * 0.5 - 0.02), 0.98, -0.62), 0.07, Color(0.2, 0.19, 0.18), 10)
		kit.rod("metal", Vector3(s * LONG * 0.5, 0.98, 0.62), Vector3(s * (PITCH * 0.5 - 0.02), 0.98, 0.62), 0.07, Color(0.2, 0.19, 0.18), 10)
	StationShapes.curved_roof(kit, LONG + 0.16, HALF + 0.09, EAVES, 0.42, Color(0.245, 0.225, 0.20))
	kit.box("painted", Vector3(0, EAVES + 0.33, 0), Vector3(LONG - 0.1, 0.05, 0.12), Color(0.55, 0.50, 0.40))
	for i in 5:
		kit.turned("matt", kit.place((i - 2) * 2.7, EAVES + 0.40, 0), [[0.11, 0.0], [0.10, 0.10], [0.16, 0.13], [0.13, 0.19], [0.0, 0.21]], 10, Color(0.20, 0.185, 0.17))
	for x in BENCHES:
		_benches(kit, x, true, true)
	_benches(kit, -LONG * 0.5 + 0.14, true, false)
	_benches(kit, LONG * 0.5 - 0.14, false, true)
	# Racks for the luggage over the windows on the far side.
	for i in 5:
		kit.rod("timber", Vector3(-LONG * 0.5 + 0.1, FLOOR + 1.98, HALF - 0.12 - i * 0.10), Vector3(LONG * 0.5 - 0.1, FLOOR + 1.98, HALF - 0.12 - i * 0.10), 0.016)


## A side of the carriage: boards below, a row of barred windows, two doors.
static func _side(kit: Craft, s: float) -> void:
	var z := s * (HALF - 0.03)
	var holes: Array = []
	for x in DOORS:
		holes.append([x, DOOR_HALF, 0.0, DOOR_TALL])
	for x in WINDOWS:
		holes.append([x, WINDOW.x * 0.5, SILL, SILL + WINDOW.y])
	holes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var top := EAVES - FLOOR
	var x := -LONG * 0.5
	for h: Array in holes + [[LONG * 0.5, 0.0, 0.0, 0.0]]:
		_boards(kit, x, float(h[0]) - float(h[1]), 0.0, top, z, s)
		if float(h[1]) > 0.0:
			_boards(kit, float(h[0]) - float(h[1]), float(h[0]) + float(h[1]), 0.0, float(h[2]), z, s)
			_boards(kit, float(h[0]) - float(h[1]), float(h[0]) + float(h[1]), float(h[3]), top, z, s)
		x = float(h[0]) + float(h[1])
	for y: float in [0.05, SILL - 0.06, SILL + WINDOW.y + 0.07, top - 0.05]:
		for part: Array in [[-LONG * 0.5, DOORS[0] - DOOR_HALF], [DOORS[0] + DOOR_HALF, DOORS[1] - DOOR_HALF], [DOORS[1] + DOOR_HALF, LONG * 0.5]]:
			kit.box("painted", Vector3((part[0] + part[1]) * 0.5, FLOOR + y, z + s * 0.040), Vector3(part[1] - part[0], 0.055, 0.030), LINE if y == SILL - 0.06 else PAINT * 0.8, Vector3.ZERO, 0.006)
	for w in WINDOWS:
		for i in 4:
			kit.rod("iron", Vector3(w - WINDOW.x * 0.5, FLOOR + SILL + 0.12 + i * 0.17, z), Vector3(w + WINDOW.x * 0.5, FLOOR + SILL + 0.12 + i * 0.17, z), 0.011, Color.WHITE, 5)
		for e: float in [-1.0, 1.0]:
			kit.box("painted", Vector3(w + e * (WINDOW.x * 0.5 + 0.03), FLOOR + SILL + WINDOW.y * 0.5, z + s * 0.030), Vector3(0.07, WINDOW.y + 0.10, 0.045), PAINT * 0.72, Vector3.ZERO, 0.006)
	for d in DOORS:
		for e: float in [-1.0, 1.0]:
			kit.box("painted", Vector3(d + e * (DOOR_HALF + 0.03), FLOOR + DOOR_TALL * 0.5, z + s * 0.02), Vector3(0.07, DOOR_TALL + 0.06, 0.075), PAINT * 0.72, Vector3.ZERO, 0.006)
			kit.rod("brassware", Vector3(d + e * (DOOR_HALF + 0.12), FLOOR + 0.45, z + s * 0.085), Vector3(d + e * (DOOR_HALF + 0.12), FLOOR + 1.45, z + s * 0.085), 0.014)
		if s < 0.0:
			# Folded back against the wall inside.
			kit.box("painted", Vector3(d + DOOR_HALF + 0.44, FLOOR + 0.97, z + 0.10), Vector3(0.80, 1.90, 0.035), PAINT * 1.15, Vector3.ZERO, 0.005)
			kit.box("painted", Vector3(d + DOOR_HALF + 0.44, FLOOR + 0.97, z + 0.125), Vector3(0.56, 1.60, 0.02), PAINT * 0.9, Vector3.ZERO, 0.005)
		else:
			kit.box("painted", Vector3(d, FLOOR + 0.97, z), Vector3(DOOR_HALF * 2.0, 1.94, 0.035), PAINT * 1.1, Vector3.ZERO, 0.005)
			kit.box("painted", Vector3(d, FLOOR + 0.60, z + 0.025), Vector3(DOOR_HALF * 1.5, 0.80, 0.03), PAINT * 0.9, Vector3.ZERO, 0.005)


## Upright boards from x `from` to `to`, between two heights above the floor.
static func _boards(kit: Craft, from: float, to: float, low: float, high: float, z: float, s: float) -> void:
	if to - from < 0.02 or high - low < 0.02:
		return
	var count := maxi(1, roundi((to - from) / (0.19 if not kit.coarse else 0.30)))
	var wide := (to - from) / count
	for i in count:
		kit.box("painted", Vector3(from + (i + 0.5) * wide, FLOOR + (low + high) * 0.5, z + s * kit.rng.randf_range(0.0, 0.004)), Vector3(wide - 0.006, high - low, 0.055),
				PAINT * kit.rng.randf_range(0.82, 1.16), Vector3.ZERO, 0.004)


static func _end(kit: Craft, s: float) -> void:
	var x := s * (LONG * 0.5 - 0.03)
	for i in 10:
		kit.box("painted", Vector3(x, (FLOOR + EAVES + 0.12) * 0.5, (i - 4.5) * 0.29), Vector3(0.055, EAVES - FLOOR + 0.12, 0.284), PAINT * kit.rng.randf_range(0.82, 1.12), Vector3.ZERO, 0.004)
	kit.box("painted", Vector3(x, EAVES + 0.20, 0), Vector3(0.05, 0.22, 2.0), PAINT * 0.9, Vector3.ZERO, 0.004)


## A back with slatted seats on one or both sides of it. The way through is on the platform's side.
static func _benches(kit: Craft, x: float, after: bool, before: bool) -> void:
	for i in 4:
		kit.box("painted", Vector3(x, FLOOR + 0.60 + i * 0.14, 0.72), Vector3(0.035, 0.115, 1.34), WOOD * kit.rng.randf_range(0.85, 1.15), Vector3.ZERO, 0.004)
	kit.box("painted", Vector3(x, FLOOR + 0.56, 0.06), Vector3(0.06, 1.10, 0.06), WOOD * 0.8, Vector3.ZERO, 0.006)
	for side: float in ([1.0] if after else []) + ([-1.0] if before else []):
		for i in 4:
			kit.box("painted", Vector3(x + side * (0.08 + i * 0.105), FLOOR + 0.44, 0.72), Vector3(0.090, 0.028, 1.34), WOOD * kit.rng.randf_range(0.9, 1.25), Vector3.ZERO, 0.004)
		kit.box("painted", Vector3(x + side * 0.40, FLOOR + 0.21, 0.10), Vector3(0.05, 0.42, 0.05), WOOD * 0.8)

## Handholds, the arched ribs of the roof, the two halves of each sash,
## the column of brass screws on the back of a seat. Only the coach the
## child can enter needs the detail seen at arm's length.
static func inside(k: Craft) -> void:
	var soot := Color(0.088,0.062,0.045)
	var brass := Color(0.86,0.71,0.42)
	var timber := Color(0.46,0.31,0.21)
	var rack := FLOOR+1.998
	var end := LONG/2-0.10
	k.box("timber",Vector3(0,rack-0.024,0.865),Vector3(LONG-0.24,0.071,0.068),timber)
	k.rod("brassware",Vector3(-end,rack+0.091,0.86),Vector3(end,rack+0.091,0.86),0.014,brass)
	for i in 8:
		var x := -6.46 + 1.84*i
		var ribs: Array[Vector3] = []
		for j in 17:
			var offset := 1.0-j/8.0
			ribs.append(Vector3(x,EAVES+0.326-0.42*offset*offset,HALF*offset*0.965))
		k.wire("timber",ribs,0.044,timber)
		k.rod("iron",Vector3(x,rack-0.041,0.825),Vector3(x,rack-0.041,1.41),0.027)
		k.rod("iron",Vector3(x,rack-0.04,0.85),Vector3(x,rack+0.62,0.75),0.022)
		k.rod("iron",Vector3(x,rack-0.02,0.86),Vector3(x,rack+0.1,0.86),0.022)
	for s: float in [-1,1]:
		var z := s*(HALF-0.079)
		for w in WINDOWS:
			for y: float in [FLOOR+SILL-0.044,FLOOR+SILL+WINDOW.y+0.04]:
				k.box("timber",Vector3(w,y,z),Vector3(0.99,0.089,0.11),timber)
			for m: float in [-1,1]:
				var post := Vector3(w+0.441*m,FLOOR+SILL+0.38,z)
				k.box("timber",post,Vector3(0.077,0.80,0.084),timber)
				var lock := post+Vector3(0,-0.29,-0.049*s)
				k.box("brassware",lock,Vector3(0.046,0.12,0.016),brass)
				k.rod("brassware",lock,lock+Vector3(-m*0.011,-0.033,-s*0.061),0.012)
		k.box("timber",Vector3(0,FLOOR+0.065,z),Vector3(LONG-0.21,0.124,0.05),soot)
		for d in DOORS:
			for h: float in [0.41,1.53]:
				var hinge := Vector3(d+DOOR_HALF+0.032,FLOOR+h,z)
				k.box("iron",hinge,Vector3(0.184,0.075,0.026),soot)
				k.rod("brassware",hinge-Vector3.UP*0.055,hinge+Vector3.UP*0.055,0.023)
		for i in 13:
			var z0 := -1.288+i*0.209
			k.box("matt",Vector3(end*s,FLOOR+1.134,z0),Vector3(0.008,2.2,0.007),soot)
	for i in 11:
		var z := -1.29+i*0.25
		k.box("matt",Vector3(0,FLOOR+0.0008,z),Vector3(LONG-0.17,0.0015,0.008),soot,Vector3.ZERO,0)
	for x in BENCHES:
		k.box("timber",Vector3(x,FLOOR+1.129,0.72),Vector3(0.119,0.047,1.38),timber)
		for z: float in [0.057,1.323]:
			for y: float in [0.47,0.72,1.03]:
				k.rod("brassware",Vector3(x-0.052,FLOOR+y,z),Vector3(x+0.052,FLOOR+y,z),0.013)
		k.set_at(Craft.place(x+0.29,FLOOR,0.67,Vector3(0,x*9,0)),func() -> void: Things.shoes(k))
	# Cloth, reed baskets and tin cases tied down with lengths of rope.
	var natural := Color(0.73,0.61,0.43)
	var madder := Color(0.28,0.034,0.017)
	var blue := Color(0.038,0.121,0.165)
	for x: float in [-5.42,-2.65,-1.81,2.54,4.93]:
		k.set_at(Craft.place(x,rack,1.118,Vector3(0,x*1.05,0)),func() -> void:
			Things.folded(k,[natural,madder,blue,natural,madder] if x<0 else [blue,soot,natural,blue],Vector2(0.65,0.43)))
		for a: float in [-0.17,0.17]:
			k.wire("cane",[Vector3(x+a,rack+0.118,1.376),Vector3(x+a,rack+0.27,1.334),Vector3(x+a,rack+0.27,0.889),Vector3(x+a,rack-0.016,0.875)],0.012,natural)
	for x: float in [-3.86,1.44,5.91]:
		var suitcase := Vector3(x,rack+0.14,1.12)
		k.box("painted",suitcase,Vector3(0.733,0.28,0.412),_case_paint(x))
		k.box("metal",suitcase+Vector3(0,0.045,0),Vector3(0.747,0.02,0.43),brass)
		for s: float in [-1,1]:
			k.box("brassware",suitcase+Vector3(s*0.25,0.022,-0.22),Vector3(0.062,0.084,0.024),brass)
		k.wire("iron",[suitcase+Vector3(-0.094,0,-0.2),suitcase+Vector3(-0.094,-0.02,-0.26),suitcase+Vector3(0.094,-0.02,-0.26),suitcase+Vector3(0.094,0,-0.2)],0.013)
	for x: float in [-4.77,-0.46,3.36]:
		k.set_at(Craft.place(x,rack,1.104),func() -> void: Things.basket(k,0.239,0.227))
	k.set_at(Craft.place(-3.54,FLOOR+1.13,0.39,Vector3(0,90,0)),func() -> void:
		Things.on_peg(k,madder,0.62,0.57,"line_print"))
	k.set_at(Craft.place(1.18,FLOOR+1.13,0.77,Vector3(0,-90,0)),func() -> void:
		Things.on_peg(k,blue,0.66,0.44,"line_stripes"))


static func _case_paint(x: float) -> Color:
	return Color(0.049,0.155,0.151) if x>0 else Color(0.165,0.048,0.022)
