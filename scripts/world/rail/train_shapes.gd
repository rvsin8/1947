extends RefCounted
## The third-class coaches. Everything lies along X, the top of the
## rails at Y zero and the platform towards negative Z.

const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const StationShapes := preload("res://scripts/world/rail/station_shapes.gd")

const IRONWORK := Color(0.043, 0.037, 0.034)
const PAINT := Color(0.245, 0.070, 0.038)  ## The carriages: a dull red-brown.
const LINE := Color(0.62, 0.52, 0.30)
const POLISHED := Color(1.0, 0.86, 0.47)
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
static func coach(kit: Craft, board_here: bool, rolling := false) -> void:
	kit.box("iron", Vector3(0, FLOOR - 0.17, 0), Vector3(LONG, 0.24, 2.1))
	kit.soft_box("timber", kit.place(0, FLOOR - 0.03, 0), Vector3(LONG, 0.06, HALF * 2.0), {"edge": 0.0, "grain": Vector3.RIGHT, "color": Color(0.92, 0.86, 0.80)})
	for s: float in [-1.0, 1.0]:
		_side(kit, s, board_here)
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
static func _side(kit: Craft, s: float, board_here: bool) -> void:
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
	_rails(kit, z, s, top)
	for w in WINDOWS:
		# Keep a clear line out between the middle two bars at the child's 1.40 m.
		for lift: float in [0.10, 0.26, 0.52, 0.68]:
			var y := FLOOR + SILL + lift
			kit.rod("iron", Vector3(w - WINDOW.x * 0.5, y, z), Vector3(w + WINDOW.x * 0.5, y, z), 0.011, Color.WHITE, 5)
		if board_here:
			kit.box("painted", Vector3(w, FLOOR + SILL - 0.014, z - s * 0.052), Vector3(0.87, 0.035, 0.10), WOOD * 1.32, Vector3.ZERO, 0.008)
		for e: float in [-1.0, 1.0]:
			kit.box("painted", Vector3(w + e * (WINDOW.x * 0.5 + 0.03), FLOOR + SILL + WINDOW.y * 0.5, z + s * 0.030), Vector3(0.07, WINDOW.y + 0.10, 0.045), PAINT * 0.72, Vector3.ZERO, 0.006)
	for d in DOORS:
		var entrance := board_here and s < 0.0
		for e: float in [-1.0, 1.0]:
			kit.box("painted", Vector3(d + e * (DOOR_HALF + 0.03), FLOOR + DOOR_TALL * 0.5, z + s * 0.02), Vector3(0.07, DOOR_TALL + 0.06, 0.075), PAINT * 0.72, Vector3.ZERO, 0.006)

		if entrance:
			_threshold(kit, d)
			# Folded back against the wall inside.
			kit.box("painted", Vector3(d + DOOR_HALF + 0.44, FLOOR + 0.97, z + 0.10), Vector3(0.80, 1.90, 0.035), PAINT * 1.15, Vector3.ZERO, 0.005)
			kit.box("painted", Vector3(d + DOOR_HALF + 0.44, FLOOR + 0.97, z + 0.125), Vector3(0.56, 1.60, 0.02), PAINT * 0.9, Vector3.ZERO, 0.005)
		else:
			_shut(kit, d, z)


## The eaves catch soot at the roof seam. Behind the window rails,
## old coach paint shows in the narrow spaces between the beads.
static func _rails(k: Craft, z: float, s: float, top: float) -> void:
	k.box("gloss", Vector3(0, EAVES - 0.094, z + s * 0.054), Vector3(LONG, 0.136, 0.082), IRONWORK)
	k.box("gloss", Vector3(0, EAVES - 0.172, z + s * 0.076), Vector3(LONG, 0.021, 0.054), Color(0.37, 0.235, 0.135))
	k.box("painted", Vector3(0, EAVES - 0.25, z + s * 0.032), Vector3(LONG, 0.124, 0.022), PAINT * 0.58)
	for part: Array in [[-LONG * 0.5, DOORS[0] - DOOR_HALF], [DOORS[0] + DOOR_HALF, DOORS[1] - DOOR_HALF], [DOORS[1] + DOOR_HALF, LONG * 0.5]]:
		var mid: float = (part[0] + part[1]) * 0.5
		var span: float = part[1] - part[0]
		for y: float in [0.12, SILL - 0.123, top - 0.47]:
			k.box("gloss", Vector3(mid, FLOOR + y, z + s * 0.053), Vector3(span, 0.018, 0.018), LINE * 0.62, Vector3.ZERO, 0.0)
		k.box("gloss", Vector3(mid, FLOOR + 0.037, z + s * 0.06), Vector3(span, 0.058, 0.04), IRONWORK)
		var panels := maxi(roundi(span / 1.15), 1)
		for i in range(1, panels):
			var rib: float = part[0] + span * i / panels
			k.box("painted", Vector3(rib, FLOOR + 0.473, z + s * 0.046), Vector3(0.048, 0.661, 0.046), PAINT * 0.70)


## Only the scuff plate projects beyond the foot of the door. The upper
## edge is one narrow streak, rubbed smooth by the middle of a thousand soles.
static func _threshold(k: Craft, d: float) -> void:
	var base := Vector3(d, FLOOR, -HALF)
	k.box("timber", base + Vector3(0, -0.061, -0.042), Vector3(0.916, 0.112, 0.166), Color(0.61, 0.42, 0.32), Vector3.ZERO, 0.009)
	k.box("gloss", base + Vector3(0, -0.017, -0.078), Vector3(0.908, 0.034, 0.125), Color(0.40, 0.235, 0.079), Vector3.ZERO, 0.006)
	k.box("gloss", base + Vector3(0, -0.010, -0.142), Vector3(0.852, 0.020, 0.017), Color(1.0, 0.765, 0.385), Vector3(15, 0, 0), 0.002)
	k.rod("gloss", base + Vector3(-0.30, -0.002, -0.144), base + Vector3(0.28, -0.002, -0.144), 0.006, Color(1.0, 0.94, 0.72), 5)
	for side: float in [-1, 1]:
		var rivet := base + Vector3(side * 0.389, -0.053, -0.126)
		k.rod("brassware", rivet, rivet + Vector3.FORWARD * 0.011, 0.012)
		var foot := base + Vector3(side * 0.38, -0.09, -0.072)
		k.rod("iron", foot, foot + Vector3(0, -0.29, -0.065), 0.024)
	# The hand finds a rounded rail even before the foot finds the step.
	var night := Color(0.034, 0.032, 0.037)
	for side: float in [-1, 1]:
		var jamb := base + Vector3(side * (DOOR_HALF + 0.014), 0.977, 0.041)
		k.box("timber", jamb, Vector3(0.064, 1.948, 0.175), Color(0.49, 0.32, 0.26), Vector3.ZERO, 0.009)
		k.box("gloss", jamb + Vector3(side * 0.03, 0, -0.095), Vector3(0.020, 1.951, 0.020), night)
		var rail := base + Vector3(side * (DOOR_HALF + 0.132), 0.42, -0.096)
		k.rod("gloss", rail, rail + Vector3.UP * 1.045, 0.019, Color(0.50, 0.327, 0.155), 8)
		k.rod("brassware", rail + Vector3.UP * 0.21, rail + Vector3.UP * 0.90, 0.0205, Color(1.0, 0.98, 0.89), 8)
		for end: float in [0, 1.045]:
			var grip := rail + Vector3.UP * end
			k.box("gloss", grip + Vector3.BACK * 0.08, Vector3(0.083, 0.149, 0.025), night)
			k.rod("gloss", grip, grip + Vector3.BACK * 0.088, 0.022, night, 6)
			k.rod("brassware", grip - Vector3.UP * 0.025, grip + Vector3.UP * 0.025, 0.029)
	k.box("timber", base + Vector3(0, 1.996, 0.00), Vector3(1.072, 0.104, 0.118), Color(0.61, 0.43, 0.36))
	k.box("gloss", base + Vector3(0, 2.023, -0.067), Vector3(1.106, 0.016, 0.022), LINE)


## Door opposite the open step. The upper light admits a strip of sky
## through four bars. Under it, a recessed panel and a latch.
static func _shut(k: Craft, d: float, z: float) -> void:
	var base := Vector3(d, FLOOR, z)
	var enamel := Color(0.055, 0.106, 0.113)
	k.box("painted", base + Vector3(0, 0.461, 0), Vector3(0.921, 0.923, 0.05), enamel)
	k.box("painted", base + Vector3(0, 1.83, 0), Vector3(0.921, 0.262, 0.05), enamel)
	for side: float in [-1, 1]:
		k.box("painted", base + Vector3(side * 0.391, 1.31, 0), Vector3(0.143, 0.785, 0.053), enamel)
		k.box("timber", base + Vector3(side * 0.341, 0.91, -0.044), Vector3(0.048, 1.721, 0.044), Color(0.86, 0.71, 0.56))
		k.box("painted", base + Vector3(0, 0.452, side * 0.033), Vector3(0.535, 0.594, 0.022), enamel * 1.25)
	for y: float in [0.075, 0.834, 0.935, 1.704]:
		k.box("timber", base + Vector3(0, y, -0.047), Vector3(0.683, 0.071, 0.049), Color(0.87, 0.70, 0.50))
	for i in 4:
		var bar := base + Vector3(0, 1.04 + i * 0.17, 0)
		k.rod("iron", bar + Vector3.LEFT * 0.35, bar + Vector3.RIGHT * 0.35, 0.012, Color.WHITE, 5)
	k.box("gloss", base + Vector3(-0.37, 0.87, -0.09), Vector3(0.132, 0.088, 0.05), IRONWORK)
	k.rod("brassware", base + Vector3(-0.41, 0.88, -0.13), base + Vector3(-0.252, 0.88, -0.13), 0.021)


## Only one coach can be entered. Build its close joinery on the same
## material sheets as the rest of the train. The head of the sill is
## low enough for a standing child, above the eyes when crouched.
static func inside_frame(kit: Craft) -> void:
	for d in DOORS:
		for height: float in [0.41, 1.53]:
			_hinge(kit, d, height)
		var inner := Vector3(d - DOOR_HALF - 0.04, FLOOR + 0.935, -HALF + 0.129)
		kit.box("timber", inner, Vector3(0.103, 1.872, 0.063), Color(0.70, 0.56, 0.39))
		kit.rod("brassware", inner + Vector3(0.037, -0.916, 0.024), inner + Vector3(0.037, 0.939, 0.024), 0.010)
		var stile := Vector3(d + DOOR_HALF + 0.096, FLOOR + 0.975, -HALF + 0.152)
		kit.box("timber", stile, Vector3(0.124, 1.89, 0.039), Color(0.55, 0.39, 0.29))
		kit.box("gloss", stile + Vector3(0.064, 0, 0.016), Vector3(0.011, 1.879, 0.012), IRONWORK)
	for side: float in [-1, 1]:
		for w: float in WINDOWS:
			# The open leaf already sits against the end window.
			if side < 0 and w > DOORS[1]:
				continue
			var foot := Vector3(w, FLOOR + SILL, side * (HALF - 0.081))
			var wood := Color(0.66, 0.49, 0.35)
			for h: float in [-0.043, WINDOW.y + 0.043]:
				kit.box("timber", foot + Vector3.UP * h, Vector3(0.99, 0.086, 0.12), wood, Vector3.ZERO, 0.007)
			kit.box("gloss", foot + Vector3(0, -0.012, -side * 0.061), Vector3(0.82, 0.014, 0.007), Color(0.42, 0.236, 0.119))
			for end: float in [-1, 1]:
				var post := foot + Vector3(end * 0.436, WINDOW.y * 0.5, 0)
				kit.box("timber", post, Vector3(0.081, WINDOW.y, 0.116), wood * 0.85, Vector3.ZERO, 0.005)
				var iron := foot + Vector3(end * 0.394, 0, side * 0.047)
				kit.box("gloss", iron + Vector3.UP * 0.38, Vector3(0.018, 0.752, 0.051), IRONWORK)
				for i in 4:
					var socket := iron + Vector3(0, 0.12 + i * 0.17, side * 0.004)
					kit.rod("gloss", socket, socket - Vector3.RIGHT * end * 0.022, 0.019, Color(0.143, 0.118, 0.093), 8)
				var latch := post + Vector3(0, -0.245, -side * 0.063)
				kit.box("gloss", latch, Vector3(0.057, 0.124, 0.016), IRONWORK)
				for v: float in [-0.049, 0.049]:
					var nail := latch + Vector3(0, v, 0)
					kit.rod("brassware", nail, nail + Vector3(0, 0, -side * 0.012), 0.006)
				kit.rod("brassware", latch, latch + Vector3(-end * 0.011, 0.021, -side * 0.058), 0.013)


## A hinge seen inches from the eye, with a pin through its two leaves.
static func _hinge(k: Craft, d: float, h: float) -> void:
	var pivot := Vector3(d + DOOR_HALF + 0.035, FLOOR + h, -HALF + 0.188)
	k.box("gloss", pivot + Vector3(0.060, 0, -0.008), Vector3(0.126, 0.072, 0.016), IRONWORK)
	k.rod("gloss", pivot - Vector3.UP * 0.061, pivot + Vector3.UP * 0.061, 0.018, Color(0.44, 0.27, 0.095), 9)
	for side: float in [-1, 1]:
		var tip := pivot + Vector3.UP * 0.053 * side
		k.rod("gloss", tip, tip + Vector3.UP * 0.012 * side, 0.022, Color(0.87, 0.59, 0.24), 9)
	for offset: float in [0.034, 0.104]:
		var screw := pivot + Vector3.RIGHT * offset
		k.rod("brassware", screw, screw + Vector3.BACK * 0.006, 0.008)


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

## Handholds, the arched ribs of the roof, what lies on the racks, the
## column of brass screws on the back of a seat. Only the coach the child
## can enter needs the detail seen at arm's length. Its window and door
## frames are in inside_frame().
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
		# The board along the floor leaves the open doors free.
		var from := -LONG/2+0.105
		for d: float in ([] if s>0 else DOORS)+[LONG/2-0.105+DOOR_HALF]:
			k.box("timber",Vector3((from+d-DOOR_HALF)/2,FLOOR+0.065,z),Vector3(d-DOOR_HALF-from,0.124,0.05),soot)
			from = d+DOOR_HALF
		for d in ([] if s<0 else DOORS):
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
