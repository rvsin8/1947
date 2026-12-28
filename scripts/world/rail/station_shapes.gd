extends RefCounted
## The shapes of the railway station: a brick front with two clock towers and an arched way in, the
## hall, the platform under its iron roof, and what stands about there. A stylised small station, not a
## survey of the real one (see data/historical_claims.json). Fronts are built facing +z.

const Craft := preload("res://scripts/world/detail/craft.gd")
const Lettering := preload("res://scripts/core/lettering.gd")

const BRICK := "brickwork"
const TRIM := "limewash"
const CREAM := Color(0.80, 0.74, 0.60)
const BRONZE := Color(0.55, 0.34, 0.13)
const IRON := Color(0.045, 0.075, 0.062)
const TEAK := Color(0.165, 0.085, 0.040)
const CHALK := Color(0.86, 0.85, 0.80)
const SLATE := Color(0.028, 0.034, 0.032)
const ROUND := 10

## The gauge is measured between the running faces of the two heads.
const GAUGE := 1.6764
const HEAD := .068
const CENTRE := (GAUGE+HEAD)*.5
const TOP := .256


# ---------------------------------------------------------------- walls with arches

## A wall from x `from` to `to`, its front at z 0 and `thick` deep, with arched openings: each
## [middle, half its width, height where the arch begins, sill, rise of the arch].
static func arcade(kit: Craft, from: float, to: float, foot: float, tall: float, thick: float, arches: Array, kind := BRICK, trim := true) -> void:
	var x := from
	for a: Array in arches:
		var mid := float(a[0])
		var half := float(a[1])
		var spring := float(a[2])
		var sill := float(a[3])
		var rise := float(a[4])
		_field(kit, kind, x, mid - half, foot, tall, thick)
		if sill > foot + 0.01:
			_field(kit, kind, mid - half, mid + half, foot, sill, thick)
			kit.quad(kind, Transform3D.IDENTITY, [Vector3(mid - half, sill, 0), Vector3(mid + half, sill, 0), Vector3(mid + half, sill, -thick), Vector3(mid - half, sill, -thick)])
		var curve: Array[Vector2] = []
		for i in ROUND + 1:
			var turn := PI * (1.0 - float(i) / ROUND)
			curve.append(Vector2(mid + half * cos(turn), spring + rise * sin(turn)))
		for i in ROUND:
			var p := curve[i]
			var q := curve[i + 1]
			kit.quad(kind, Transform3D.IDENTITY, [Vector3(q.x, tall, 0), Vector3(p.x, tall, 0), Vector3(p.x, p.y, 0), Vector3(q.x, q.y, 0)])
			kit.quad(kind, Transform3D.IDENTITY, [Vector3(p.x, tall, -thick), Vector3(q.x, tall, -thick), Vector3(q.x, q.y, -thick), Vector3(p.x, p.y, -thick)])
			kit.quad(kind, Transform3D.IDENTITY, [Vector3(p.x, p.y, 0), Vector3(p.x, p.y, -thick), Vector3(q.x, q.y, -thick), Vector3(q.x, q.y, 0)])
		for s: float in [-1.0, 1.0]:
			var jamb := [Vector3(mid + s * half, sill, -thick if s < 0.0 else 0.0), Vector3(mid + s * half, sill, 0.0 if s < 0.0 else -thick)]
			kit.quad(kind, Transform3D.IDENTITY, [jamb[1], jamb[0], jamb[0] + Vector3(0, spring - sill, 0), jamb[1] + Vector3(0, spring - sill, 0)])
		if trim:
			_round_trim(kit, mid, half, spring, rise)
			if sill > foot + 0.01:
				kit.box(TRIM, Vector3(mid, sill - 0.05, 0.05), Vector3(half * 2.0 + 0.34, 0.11, 0.20), Color.WHITE, Vector3.ZERO, 0.012)
		x = mid + half
	_field(kit, kind, x, to, foot, tall, thick)


## The plain wall between two openings, front and back.
static func _field(kit: Craft, kind: String, from: float, to: float, low: float, high: float, thick: float) -> void:
	if to - from < 0.01 or high - low < 0.01:
		return
	kit.quad(kind, Transform3D.IDENTITY, [Vector3(to, high, 0), Vector3(from, high, 0), Vector3(from, low, 0), Vector3(to, low, 0)])
	kit.quad(kind, Transform3D.IDENTITY, [Vector3(from, high, -thick), Vector3(to, high, -thick), Vector3(to, low, -thick), Vector3(from, low, -thick)])


## Cut stones round an arch, and a keystone.
static func _round_trim(kit: Craft, mid: float, half: float, spring: float, rise: float) -> void:
	var count := maxi(7, roundi(half * 9.0) | 1)
	for i in count:
		var turn := PI * (i + 0.5) / count
		var at := Vector3(mid + (half + 0.11) * cos(turn), spring + (rise + 0.11) * sin(turn), 0.015)
		var tall := 0.30 if i == count / 2 else 0.22
		kit.soft_box(TRIM, kit.place(at.x, at.y, at.z, Vector3(0, 0, rad_to_deg(turn) - 90.0)), Vector3(PI * (half + 0.11) / count - 0.012, tall, 0.11 if i != count / 2 else 0.16),
				{"edge": 0.010, "color": kit.vary(0.10)})
	for s: float in [-1.0, 1.0]:
		kit.box(TRIM, Vector3(mid + s * (half + 0.11), spring - 0.05, 0.025), Vector3(0.28, 0.12, 0.14), Color.WHITE, Vector3.ZERO, 0.012)


## A row of battlements along the top of a wall.
static func battlements(kit: Craft, from: float, to: float, y: float, deep: float, at_z := 0.0) -> void:
	kit.box(TRIM, Vector3((from + to) * 0.5, y + 0.05, at_z - deep * 0.5 + 0.03), Vector3(to - from + 0.10, 0.13, deep + 0.16), Color.WHITE, Vector3.ZERO, 0.014)
	var count := maxi(2, roundi((to - from) / 0.95))
	var step := (to - from) / count
	for i in count:
		kit.soft_box(BRICK, kit.place(from + (i + 0.5) * step, y + 0.36, at_z - deep * 0.5), Vector3(step * 0.56, 0.52, deep), {"edge": 0.012, "color": kit.vary(0.06)})
		kit.box(TRIM, Vector3(from + (i + 0.5) * step, y + 0.645, at_z - deep * 0.5), Vector3(step * 0.56 + 0.07, 0.07, deep + 0.08), kit.vary(0.08), Vector3.ZERO, 0.012)


## A square tower, its front at z 0, with a slit of a window and a clock's round place high up.
static func tower(kit: Craft, x: float, wide: float, deep: float, tall: float) -> void:
	kit.soft_box(BRICK, kit.place(x, tall * 0.5 - 0.1, -deep * 0.5), Vector3(wide, tall, deep), {"edge": 0.05, "cell": 2.2, "skip": [Craft.BOTTOM]})
	for y: float in [0.30, tall * 0.62, tall - 0.42]:
		kit.box(TRIM, Vector3(x, y, -deep * 0.5), Vector3(wide + 0.16, 0.15, deep + 0.16), kit.vary(0.05), Vector3.ZERO, 0.014)
	for s: float in [-1.0, 1.0]:
		for k in int(tall / 0.62):
			kit.box(TRIM, Vector3(x + s * (wide * 0.5 - 0.10), 0.72 + k * 0.62, -0.02), Vector3(0.24 if k % 2 == 0 else 0.34, 0.27, 0.09), kit.vary(0.10), Vector3.ZERO, 0.010)
	for side: float in [-1, 1]:
		var opening := Vector3(x + side * 0.396, tall - 2.36, 0.035)
		kit.box("gloss", opening, Vector3(0.347, 1.361, 0.07), Color(0.013, 0.017, 0.020))
		for i in 7:
			kit.box("timber", opening + Vector3(0, i * 0.18 - 0.56, 0.044), Vector3(0.326, 0.079, 0.048), Color(0.44, 0.45, 0.46), Vector3(18, 0, 0), 0)
		kit.box(TRIM, opening + Vector3(0, -0.693, 0.036), Vector3(0.46, 0.111, 0.142), Color.WHITE)
		kit.box(TRIM, opening + Vector3(0, 0.665, 0.036), Vector3(0.465, 0.16, 0.12), Color.WHITE)
	var slit := Vector3(x, tall * 0.40, 0.02)
	kit.box("gloss", slit, Vector3(0.42, 1.30, 0.053), Color(0.018, 0.020, 0.023))
	for i in 8:
		kit.box("timber", slit + Vector3(0, i * 0.16 - 0.55, 0.035), Vector3(0.398, 0.09, 0.06), Color(0.51, 0.58, 0.64), Vector3(24, 0, 0), 0)
	kit.box(TRIM, slit + Vector3(0, 0.708, 0.041), Vector3(0.62, 0.156, 0.16), Color.WHITE, Vector3.ZERO, 0.010)
	kit.box(TRIM, Vector3(x, tall * 0.40 - 0.72, 0.03), Vector3(0.66, 0.11, 0.14), Color.WHITE, Vector3.ZERO, 0.010)
	for side: Transform3D in [Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, -deep)),
			Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + wide * 0.5, 0, -deep * 0.5)), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x - wide * 0.5, 0, -deep * 0.5))]:
		kit.set_at(side, func() -> void: battlements(kit, -wide * 0.5, wide * 0.5, tall - 0.12, 0.26))


# ---------------------------------------------------------------- the clock and what is written

## Enamel dial. The small hanging clock needs a simple face and the hour
## marks must remain readable when the minute graduations disappear.
static func clock_face(kit: Craft, r: float) -> void:
	var civic := r > 0.65
	var face := Color(1.0, 0.960, 0.775) if civic else CREAM
	var ink := Color(0.014, 0.020, 0.023)
	var brass := Color(0.70, 0.466, 0.19)
	kit.turned("gloss", kit.place(0, 0, -0.03, Vector3(90, 0, 0)), [[r * 0.99, 0.0], [r * 0.985, 0.034], [0.0, 0.034]], 44 if civic else 24, face)
	kit.ring("gloss", Vector3(0, 0, 0.002), Vector3.BACK, r * 1.03, r * 0.075, IRON, 64 if civic else 32, 8)
	kit.ring("gloss", Vector3(0, 0, 0.054 * r), Vector3.BACK, r * 0.992, r * 0.018, brass, 64 if civic else 32, 6)
	for i in 60:
		var turn := TAU * i / 60.0
		var big := i % 5 == 0
		if kit.coarse and not civic and not big:
			continue
		var long := r * ((0.092 if civic else 0.18) if big else 0.048)
		var at := Vector3(sin(turn) * (r * 0.94 - long * 0.5), cos(turn) * (r * 0.94 - long * 0.5), 0.009)
		kit.box("matt", at, Vector3(r * (0.046 if big else 0.014), long, 0.005), ink, Vector3(0, 0, -rad_to_deg(turn)), 0)
	if not civic:
		return
	kit.ring("gloss", Vector3(0, 0, 0.011), Vector3.BACK, r * 0.553, 0.007, brass * 0.6, 60, 4)
	var hours := ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for i in 12:
		var where := Basis(Vector3.BACK, -TAU * i / 12.0)
		kit.set_at(Transform3D(where, where * Vector3(0, 0.717 * r, 0.010)), func() -> void:
			_numeral(kit, hours[i], ink))


static func _numeral(k: Craft, hours: String, ink: Color) -> void:
	var span := 0.0
	for c in hours:
		span += 0.061 if c == "I" else 0.141
	var pen := -span * 0.5
	for c in hours:
		if c == "I":
			k.box("matt", Vector3(pen + 0.031, 0, 0), Vector3(0.032, 0.194, 0.004), ink, Vector3.ZERO, 0)
		else:
			for side: float in [-1.0, 1.0]:
				var mid := pen + 0.070 + (side * 0.045 if c == "V" else 0.0)
				k.box("matt", Vector3(mid, 0, 0), Vector3(0.032 if side > 0 else 0.021, 0.203, 0.004), ink, Vector3(0, 0, -side * (26.0 if c == "V" else 30.0)), 0)
		pen += 0.061 if c == "I" else 0.141
	for side: float in [-1.0, 1.0]:
		k.box("matt", Vector3(0, 0.092 * side, 0.003), Vector3(span, 0.012, 0.003), ink, Vector3.ZERO, 0)


## Slender counterweight and brass pivot. Both hands are still driven
## by the town clock at their existing pivot and angle.
static func clock_hand(kit: Craft, long: float, wide: float) -> void:
	var iron := Color(0.010, 0.013, 0.017)
	kit.box("matt", Vector3(0, long * 0.42, 0), Vector3(wide * 0.86, long * 1.16, 0.008), iron, Vector3.ZERO, 0.002)
	kit.box("matt", Vector3(0, long * 0.77, 0.004), Vector3(wide * 1.17, wide * 1.17, 0.007), iron, Vector3(0, 0, 45), 0)
	kit.turned("matt", kit.place(0, 0, -0.006, Vector3(90, 0, 0)), [[wide * 1.4, 0.0], [wide * 1.3, 0.010], [0.0, 0.012]], 12, iron)
	kit.rod("gloss", Vector3(0, 0, 0.006), Vector3(0, 0, 0.013), wide * 0.55, Color(0.77, 0.47, 0.19), 10)


## Painted or chalked words, their capitals `tall` high, the middle of the line at the origin, facing +z.
static func letters(words: String, tall: float, color: Color, serif := true) -> Label3D:
	var made := Label3D.new()
	made.name = "Letters"
	made.text = words
	made.font = Lettering.serif(640, 0) if serif else Lettering.sans(600)
	made.font_size = 72
	made.outline_size = 0
	# Capitals take about two thirds of a letter's height.
	made.pixel_size = tall / (72.0 * 0.66)
	made.modulate = color
	made.shaded = true
	made.double_sided = false
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


## The black board with the trains, in a wooden frame. Its writing is laid on by the station.
static func board(kit: Craft, size: Vector2) -> void:
	kit.box("matt", Vector3(0, 0, -0.012), Vector3(size.x, size.y, 0.03), SLATE)
	for s: float in [-1.0, 1.0]:
		kit.box("painted", Vector3(s * (size.x * 0.5 + 0.035), 0, 0.012), Vector3(0.075, size.y + 0.14, 0.06), TEAK, Vector3.ZERO, 0.008)
		kit.box("painted", Vector3(0, s * (size.y * 0.5 + 0.035), 0.012), Vector3(size.x + 0.14, 0.075, 0.06), TEAK * 1.1, Vector3.ZERO, 0.008)
	# Rubbed arrises, the nails and chalk fragments caught along the lip.
	for s: float in [-1, 1]:
		kit.box("timber", Vector3(s * (size.x * 0.5 + 0.006), 0, 0.037), Vector3(0.012, size.y, 0.023), Color(1.12, 0.98, 0.77))
		kit.box("timber", Vector3(0, s * (size.y * 0.5 + 0.007), 0.039), Vector3(size.x, 0.015, 0.021), Color(1.20, 1.03, 0.78))
		for side: float in [-1, 1]:
			var nail := Vector3(s * (size.x * 0.5 + 0.038), side * (size.y * 0.5 + 0.029), 0.042)
			kit.rod("gloss", nail, nail + Vector3.BACK * 0.009, 0.012, IRON)
	for i in 11:
		var at := Vector3(kit.rng.randf_range(-0.47, 0.46), -size.y * 0.5 - 0.075, kit.rng.randf_range(0.046, 0.091))
		kit.box("matt", at, Vector3(kit.rng.randf_range(0.009, 0.029), 0.005, 0.007), CHALK * kit.rng.randf_range(0.23, 0.95), Vector3(0, i * 21, 0), 0)
	kit.box("painted", Vector3(0, -size.y * 0.5 - 0.09, 0.05), Vector3(size.x * 0.5, 0.025, 0.10), TEAK)
	kit.box("painted", Vector3(0.0, -size.y * 0.5 - 0.076, 0.094), Vector3(size.x * 0.5, 0.027, 0.012), TEAK * 1.45)
	kit.rod("matt", Vector3(-0.10, -size.y * 0.5 - 0.068, 0.05), Vector3(-0.02, -size.y * 0.5 - 0.068, 0.06), 0.008, CHALK)


## The ticket window: a counter under a grille, and behind it a shutter that is down.
static func ticket_window(kit: Craft) -> void:
	kit.box("dark", Vector3(0, 1.55, -0.02), Vector3(1.10, 0.95, 0.05))
	kit.box("painted", Vector3(0, 1.55, 0.0), Vector3(1.02, 0.88, 0.03), TEAK * 1.2)
	for i in 6:
		kit.box("painted", Vector3(0, 1.20 + i * 0.14, 0.02), Vector3(1.0, 0.012, 0.02), TEAK * 0.7)
	for i in 9:
		kit.rod("iron", Vector3((i - 4) * 0.125, 1.08, 0.075), Vector3((i - 4) * 0.125, 2.02, 0.075), 0.009)
	kit.box("painted", Vector3(0, 1.03, 0.14), Vector3(1.42, 0.06, 0.34), TEAK * 1.35, Vector3.ZERO, 0.010)
	kit.box("painted", Vector3(0, 2.10, 0.06), Vector3(1.36, 0.12, 0.15), TEAK, Vector3.ZERO, 0.010)
	for s: float in [-1.0, 1.0]:
		kit.box("painted", Vector3(s * 0.61, 1.55, 0.05), Vector3(0.10, 1.10, 0.12), TEAK, Vector3.ZERO, 0.010)
		kit.box("painted", Vector3(s * 0.55, 0.88, 0.10), Vector3(0.07, 0.30, 0.22), TEAK, Vector3.ZERO, 0.010)


# ---------------------------------------------------------------- the platform

## An iron post with its brackets, holding the roof at `tall`.
static func post(kit: Craft, tall: float) -> void:
	kit.turned("gloss", Transform3D.IDENTITY, [[0.0, 0.0], [0.155, 0.0], [0.155, 0.10], [0.105, 0.17], [0.082, 0.20], [0.078, 1.05], [0.095, 1.07], [0.095, 1.12], [0.070, 1.15], [0.062, tall - 0.22], [0.095, tall - 0.18], [0.125, tall - 0.03], [0.125, tall], [0.0, tall]], 14, IRON)
	# Cream and oxide paint survive in the flutes, with bare edges where
	# hands have rested at about the height of a child.
	kit.turned("gloss", Transform3D.IDENTITY, [[0.097, 1.103], [0.080, 1.148], [0.078, 1.204], [0.081, 1.225], [0.076, 1.243]], 14, Color(0.74, 0.586, 0.359))
	kit.turned("gloss", Transform3D.IDENTITY, [[0.095, 0.231], [0.090, 0.27], [0.082, 0.884], [0.088, 0.909]], 14, Color(0.018, 0.066, 0.062))
	for y: float in [0.20, 0.924, 1.044, 1.326, tall - 0.229]:
		kit.ring("gloss", Vector3(0, y, 0), Vector3.UP, 0.078 if y > 0.93 else 0.088, 0.010, Color(0.421, 0.282, 0.135), 20, 4)
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
		var path := []
		for i in 8:
			var turn := PI * 0.5 * i / 7.0
			path.append(Vector3(0, tall - 0.92, 0) + way * (0.07 + 0.80 * (1.0 - cos(turn))) + Vector3(0, 0.90 * sin(turn), 0))
		kit.wire("gloss", path, 0.030, IRON, 6)
		kit.rod("gloss", Vector3(0, tall - 0.03, 0), Vector3(0, tall - 0.03, 0) + way * 0.92, 0.030, IRON, 6)
		kit.ring("gloss", Vector3(0, tall - 0.24, 0) + way * 0.24, way.cross(Vector3.UP), 0.13, 0.017, IRON, 14, 5)


## The west-facing pitches of the canopy are interrupted by narrow roof
## lights. As the morning advances their shadows walk across the paving.
static func iron_roof(kit: Craft, from: float, to: float, back: Vector2, front: Vector2) -> void:
	var iron := Color(0.02, 0.051, 0.048)
	var start := from
	var bay := 0
	while start < to - 0.05:
		var west := -35.76 + bay * 6.10
		var east := west + 1.54
		if east > to - 0.25:
			_corrugated(kit, start, to, back, front)
			break
		_corrugated(kit, start, west, back, front)
		var lights := [
			[Vector3(west, back.y, back.x), Vector3(east, back.y, back.x)],
			[Vector3(west, front.y, front.x), Vector3(east, front.y, front.x)]]
		kit.sheet("glass", lights, Color(0.54, 0.65, 0.69), 0.01)
		for rail: float in [west, (west + east) * 0.5, east]:
			kit.rod("gloss", Vector3(rail, front.y, front.x), Vector3(rail, back.y, back.x), 0.036, iron, 5)
		for joint: float in [0.28, 0.72]:
			var at := back.lerp(front, joint)
			kit.box("rust", Vector3((west + east) * 0.5, at.y, at.x), Vector3(east - west, 0.064, 0.051), iron, Vector3.ZERO, 0.0)
		start = east
		bay += 1
	for u: float in [0.06, 0.5, 0.95]:
		kit.box("timber", Vector3((from + to) * 0.5, lerpf(back.y, front.y, u) - 0.09, lerpf(back.x, front.x, u)), Vector3(to - from, 0.13, 0.10), Color(0.60, 0.65, 0.70))
	# A scalloped fascia. Its cream lower edge is also visible from a coach.
	var boards := int((to - from) / 0.24)
	for i in boards:
		var x := lerpf(from, to, (i + 0.5) / boards)
		var top := front.y - 0.168 - (0.052 if i % 2 == 0 else 0.0)
		kit.box("painted", Vector3(x, top, front.x + 0.006 * (i % 2)), Vector3(0.245, 0.29, 0.02), Color(0.185, 0.258, 0.223) * kit.rng.randf_range(0.88, 1.1), Vector3.ZERO, 0)
		kit.box("matt", Vector3(x, top - 0.136, front.x + 0.006 * (i % 2)), Vector3(0.241, 0.026, 0.026), CREAM * 0.72, Vector3.ZERO, 0)
	kit.box("gloss", Vector3((from + to) * 0.5, front.y - 0.056, front.x), Vector3(to - from, 0.124, 0.109), iron)
	for i in 9:
		var x := -36.6 + 6.1 * i
		kit.rod("gloss", Vector3(x, front.y - 0.125, front.x - 0.08), Vector3(x, back.y - 0.124, back.x), 0.069, iron)
		kit.rod("gloss", Vector3(x, 4.37, 50.55), Vector3(x, 4.37, back.x), 0.046, iron)
		for j in 4:
			var z := back.x + (j + 0.5)
			var a := Vector3(x, 4.37, z)
			var b := Vector3(x, 4.88 - 0.108 * j, z - 0.43)
			kit.rod("gloss", a, b, 0.022, iron, 5)
			kit.rod("gloss", a, b + Vector3(0, -0.1, 0.93), 0.022, iron, 5)


static func _corrugated(kit: Craft, low: float, high: float, back: Vector2, front: Vector2) -> void:
	var rows := []
	var count := maxi(2, int((high - low) / (0.115 if not kit.coarse else 0.16)))
	for j in 3:
		var row := []
		var at := back.lerp(front, j / 2.0)
		for i in count + 1:
			row.append(Vector3(lerpf(low, high, float(i) / count), at.y + (0.02 if i % 2 == 0 else -0.02) + 0.012 * sin(i * 0.07 + j), at.x))
		rows.append(row)
	kit.sheet("rust", rows, Color(0.68, 0.79, 0.92), 0.012)


## Pale lime over the lower bricks behind the waiting bench. Stop short
## of every opening, so neither the door routes nor sightlines change.
static func dado(k: Craft, y: float, z: float) -> void:
	for run: Array in [[-27.0, -18.4], [-16.79, -12.61], [-10.59, -9.62], [-7.58, -4.62], [-2.56, 0.42], [1.98, 12.0]]:
		var width: float = run[1] - run[0]
		var mid: float = (run[0] + run[1]) * 0.5
		var high := 0.778 if mid < -18.0 or mid > 2.0 else 1.018
		k.box("stone", Vector3(mid, y + high * 0.5, z + 0.019), Vector3(width, high, 0.052), Color(0.63, 0.82, 0.85), Vector3.ZERO, 0.003)
		k.box("gloss", Vector3(mid, y + high, z + 0.044), Vector3(width, 0.046, 0.051), Color(0.037, 0.096, 0.083))
		k.box("gloss", Vector3(mid, y + high - 0.061, z + 0.047), Vector3(width, 0.012, 0.016), Color(0.21, 0.133, 0.077))
		k.box("stone", Vector3(mid, y + 0.091, z + 0.057), Vector3(width, 0.182, 0.074), Color(0.235, 0.248, 0.289))
	for x: float in [-18.49, -16.71, -12.77, -10.43, -9.78, -7.42, -4.76, -2.44, 0.29, 2.12]:
		k.box(TRIM, Vector3(x, 1.973, z + 0.031), Vector3(0.206, 2.383, 0.134), Color(0.87, 0.89, 0.81))
		k.box(TRIM, Vector3(x, 0.911, z + 0.052), Vector3(0.305, 0.263, 0.168), Color(0.56, 0.55, 0.5))
		k.box(TRIM, Vector3(x, 2.917, z + 0.056), Vector3(0.297, 0.123, 0.169), Color.WHITE)


## A slatted bench, `long` metres.
static func bench(kit: Craft, long: float) -> void:
	for s: float in [-1.0, 0.0, 1.0]:
		kit.box("gloss", Vector3(s * (long * 0.5 - 0.12), 0.21, 0.0), Vector3(0.05, 0.42, 0.40), IRON, Vector3.ZERO, 0.010)
		kit.box("gloss", Vector3(s * (long * 0.5 - 0.12), 0.64, -0.21), Vector3(0.045, 0.46, 0.05), IRON, Vector3(-9, 0, 0), 0.010)
	for i in 4:
		kit.box("painted", Vector3(0, 0.435, -0.15 + i * 0.105), Vector3(long, 0.030, 0.088), TEAK * kit.rng.randf_range(1.1, 1.5), Vector3.ZERO, 0.006)
	for i in 3:
		kit.box("painted", Vector3(0, 0.58 + i * 0.125, -0.205 - i * 0.018), Vector3(long, 0.095, 0.028), TEAK * kit.rng.randf_range(1.1, 1.5), Vector3(-9, 0, 0), 0.006)


## Dark green enamel fixed against the brick, with chipped cream lining.
static func wall_plate(kit: Craft) -> void:
	kit.box("gloss", Vector3(0, 0, 0.034), Vector3(1.83, 0.51, 0.068), Color(0.016, 0.063, 0.067), Vector3.ZERO, 0.012)
	for s: float in [-1.0, 1.0]:
		kit.box("matt", Vector3(0, s * 0.221, 0.069), Vector3(1.762, 0.012, 0.005), CREAM * 0.85, Vector3.ZERO, 0)
		kit.box("matt", Vector3(s * 0.876, 0, 0.069), Vector3(0.012, 0.44, 0.005), CREAM * 0.75, Vector3.ZERO, 0)
		var bolt := Vector3(s * 0.817, 0, 0.068)
		kit.rod("metal", bolt, bolt + Vector3.BACK * 0.015, 0.019, CREAM, 6)


## The board with the station's name between two posts. The letters are laid on by the station.
static func name_board(kit: Craft, wide: float) -> void:
	for s: float in [-1.0, 1.0]:
		kit.rod("gloss", Vector3(s * wide * 0.44, 0, 0), Vector3(s * wide * 0.44, 2.55, 0), 0.055, IRON, 10)
		kit.lump("gloss", Vector3(s * wide * 0.44, 2.60, 0), Vector3(0.15, 0.15, 0.15), IRON, 10)
	kit.box("painted", Vector3(0, 1.95, 0), Vector3(wide, 0.78, 0.06), Color(0.72, 0.65, 0.48), Vector3.ZERO, 0.010)
	for s: float in [-1.0, 1.0]:
		kit.box("painted", Vector3(0, 1.95 + s * 0.40, 0.0), Vector3(wide + 0.10, 0.06, 0.09), Color(0.05, 0.05, 0.045), Vector3.ZERO, 0.008)


## A post with a lantern on a bracket.
static func lamp_post(kit: Craft) -> void:
	kit.turned("gloss", Transform3D.IDENTITY, [[0.0, 0.0], [0.12, 0.0], [0.12, 0.10], [0.055, 0.18], [0.045, 2.75], [0.07, 2.80], [0.0, 2.84]], 12, IRON)
	kit.wire("gloss", [Vector3(-0.34, 2.60, 0), Vector3(0.34, 2.60, 0)], 0.014, IRON)
	kit.turned("dull_glass", kit.place(0, 2.86, 0), [[0.07, 0.0], [0.13, 0.27]], 6)
	kit.turned("gloss", kit.place(0, 3.13, 0), [[0.17, 0.0], [0.05, 0.13], [0.03, 0.19], [0.0, 0.20]], 6, IRON)


## A signal: a tall post with a ladder. The arm is a part of its own.
static func signal_post(kit: Craft) -> void:
	kit.box("timber", Vector3(0, 3.0, 0), Vector3(0.20, 6.0, 0.20), Color(1.2, 1.18, 1.1), Vector3.ZERO, 0.02)
	kit.turned("gloss", kit.place(0, 6.0, 0), [[0.15, 0.0], [0.05, 0.12], [0.02, 0.40], [0.0, 0.42]], 10, IRON)
	for s: float in [-1.0, 1.0]:
		kit.rod("iron", Vector3(s * 0.15, 0, 0.32), Vector3(s * 0.15, 5.2, 0.14), 0.014)
	for i in 14:
		kit.rod("iron", Vector3(-0.15, 0.32 + i * 0.35, 0.31 - i * 0.012), Vector3(0.15, 0.32 + i * 0.35, 0.31 - i * 0.012), 0.010)


static func signal_arm(kit: Craft) -> void:
	kit.box("painted", Vector3(0.62, 0, 0.0), Vector3(1.24, 0.24, 0.035), Color(0.42, 0.045, 0.030), Vector3.ZERO, 0.006)
	kit.box("painted", Vector3(0.98, 0, 0.004), Vector3(0.14, 0.245, 0.036), Color(0.75, 0.72, 0.64), Vector3.ZERO, 0.004)
	kit.ring("iron", Vector3(-0.10, 0, 0), Vector3.BACK, 0.10, 0.018, Color.WHITE, 14, 5)


# ---------------------------------------------------------------- the line

## Wooden trolley with an iron drawbar, low on four wheels.
static func trolley(kit: Craft) -> void:
	for s: float in [-1.0, 1.0]:
		kit.box("painted", Vector3(0, 0.47, 0.362 * s), Vector3(1.8, 0.112, 0.074), IRON)
		for end: float in [-1.0, 1.0]:
			var hub := Vector3(end * 0.612, 0.214, s * 0.394)
			kit.rod("iron", hub, hub + Vector3.UP * 0.227, 0.047)
			kit.ring("gloss", hub, Vector3.BACK, 0.182, 0.032, IRON, 14, 4)
			for i in 4:
				var by := Vector3(cos(i * PI / 4.0), sin(i * PI / 4.0), 0) * 0.168
				kit.rod("iron", hub - by, hub + by, 0.013, IRON, 4)
		kit.rod("iron", Vector3(0.884, 0.46, s * 0.31), Vector3(1.46, 1.0, s * 0.17), 0.024)
	kit.rod("timber", Vector3(1.46, 1.0, -0.26), Vector3(1.46, 1.0, 0.26), 0.036)
	for i in 9:
		kit.box("timber", Vector3((i - 4) * 0.2, 0.542, 0), Vector3(0.196, 0.047, 0.81), kit.vary(0.11))


## Telegraph wires behind the far platform. Each span hangs a little
## differently, but both wires on a crossbar bear the same weight.
static func telegraph(kit: Craft, z: float, first: float, count: int, span: float, foot := 0.75) -> void:
	for i in count:
		var x := first + i * span
		kit.rod("timber", Vector3(x, foot, z), Vector3(x, 5.91, z), 0.073, TEAK * 1.45)
		for side: float in [-1.0, 1.0]:
			var height := 5.41 + side * 0.213
			kit.box("timber", Vector3(x, height, z), Vector3(0.082, 0.079, 0.93), TEAK * 1.84)
			var tip := Vector3(x, height + 0.134, z + side * 0.36)
			kit.rod("matt", tip - Vector3.UP * 0.117, tip, 0.054, CREAM)
			if i > 0:
				kit.slack("iron", tip - Vector3.RIGHT * span, tip, 0.43 + 0.085 * (i % 2), 0.014, IRON, 12)


## The line runs in a low-walled cutting once the child is past the road.
static func boundary(kit: Craft, start: float, end: float, z: float, top: float) -> void:
	var length := end - start
	var middle := (start + end) * 0.5
	kit.box(BRICK, Vector3(middle, (top - 0.14) * 0.5, z), Vector3(length, top + 0.14, 0.30), Color(0.78, 0.74, 0.67))
	kit.box("stone", Vector3(middle, top + 0.043, z), Vector3(length, 0.086, 0.39), Color(0.82, 0.76, 0.61))
	var steps := ceili(length / 4.8)
	for i in steps:
		var x := start + length * i / steps
		kit.box(BRICK, Vector3(x, (top - 0.04) * 0.5, z), Vector3(0.34, top + 0.24, 0.50))
		kit.box("stone", Vector3(x, top + 0.153, z), Vector3(0.42, 0.114, 0.58))


## Two rails on their sleepers, from x `from` to `to`, the middle of the track at z 0.
static func track(kit: Craft, from: float, to: float) -> void:
	var middle := (from + to) * 0.5
	kit.soft_box("heap", kit.place(middle, 0.0, 0), Vector3(to - from, 0.18, 3.3), {"edge": 0.0, "color": Color(0.137, 0.136, 0.146), "skip": [Craft.BOTTOM, Craft.LEFT, Craft.RIGHT]})
	for s: float in [-1, 1]:
		kit.box("heap", Vector3(middle, 0.036, s * 1.847), Vector3(to - from, 0.032, 0.49), Color(0.121, 0.108, 0.102), Vector3(s * 8, 0, 0), 0)
	for s: float in [-1.0, 1.0]:
		var z := s*CENTRE
		var rust := Color(.19,.145,.115)
		kit.box("metal",Vector3(middle,.144,z),Vector3(to-from,.017,.134),rust,Vector3.ZERO,.0)
		kit.box("metal",Vector3(middle,.186,z),Vector3(to-from,.069,.017),rust*.81,Vector3.ZERO,.0)
		kit.box("metal",Vector3(middle,TOP-.022,z),Vector3(to-from,.035,HEAD),rust,Vector3.ZERO,.0)
		kit.box("metal",Vector3(middle,TOP-.003,z),Vector3(to-from,.006,.057),Color(.55,.53,.50),Vector3.ZERO,.0)
	var count := int((to - from) / 0.78)
	for i in count:
		var x := from + (i + 0.5) * (to - from) / count
		if kit.coarse and absf(x) > 62.0:
			continue
		if x > -32.0 and x < 27.0:
			for s: float in [-1, 1]:
				kit.box("metal", Vector3(x, 0.155, s * 0.838), Vector3(0.181, 0.038, 0.254), Color(0.067, 0.046, 0.038), Vector3.ZERO, 0)
		kit.box("timber", Vector3(x, 0.075, kit.rng.randf_range(-0.03, 0.03)), Vector3(0.25, 0.13, 2.62), Color(0.62, 0.55, 0.50) * kit.rng.randf_range(0.8, 1.15), Vector3(0, kit.rng.randf_range(-1.0, 1.0), 0), 0.0)


## A closed goods wagon, standing on its track, `long` metres along x.
static func wagon(kit: Craft, long: float, paint: Color) -> void:
	kit.box("iron", Vector3(0, 0.86, 0), Vector3(long, 0.20, 1.9))
	for s: float in [-1.0, 1.0]:
		var boards := 9
		for b in boards:
			kit.box("painted", Vector3(0, 1.10 + b * 0.235, s * 1.28), Vector3(long, 0.225, 0.05), paint * kit.rng.randf_range(0.82, 1.12), Vector3.ZERO, 0.004)
		for x: float in [-0.49, -0.17, 0.17, 0.49]:
			kit.box("iron", Vector3(x * long, 2.05, s * 1.325), Vector3(0.09, 2.15, 0.05))
		kit.box("painted", Vector3(0, 2.0, s * 1.335), Vector3(long * 0.30, 1.95, 0.04), paint * 0.85, Vector3.ZERO, 0.004)
		for x: float in [-0.33, 0.33]:
			for z: float in [-1.0, 1.0]:
				wheel(kit, Vector3(x * long, TOP + 0.45, z * CENTRE), 0.45, false)
		kit.box("painted", Vector3(s * long * 0.5, 2.05, 0), Vector3(0.05, 2.1, 2.55), paint * 0.9)
		kit.rod("iron", Vector3(s * (long * 0.5 + 0.02), 0.98, -0.62), Vector3(s * (long * 0.5 + 0.42), 0.98, -0.62), 0.06)
		kit.rod("iron", Vector3(s * (long * 0.5 + 0.02), 0.98, 0.62), Vector3(s * (long * 0.5 + 0.42), 0.98, 0.62), 0.06)
	curved_roof(kit, long + 0.10, 1.36, 3.20, 0.34, Color(0.20, 0.185, 0.17))


## A roof bent over from side to side: half as wide as `half`, its eaves at `y`.
static func curved_roof(kit: Craft, long: float, half: float, y: float, rise: float, color: Color) -> void:
	var rows := []
	for j in 9:
		var u := j / 8.0 * 2.0 - 1.0
		var row := []
		for i in 3:
			row.append(Vector3(lerpf(-long * 0.5, long * 0.5, i / 2.0), y + rise * (1.0 - u * u), u * half))
		rows.append(row)
	kit.sheet("matt", rows, color, 0.05)


## An iron wheel facing sideways. With `spokes`, one can see through it, as on an engine.
static func wheel(kit: Craft, at: Vector3, r: float, spokes: bool, color := Color(0.060, 0.052, 0.047)) -> void:
	var sides := 22 if r < 0.6 else 30
	kit.ring("gloss", at, Vector3.BACK, r - 0.045, 0.048, color, sides, 6)
	kit.ring("metal", at + Vector3(0, 0, -0.05 * signf(at.z)), Vector3.BACK, r + 0.005, 0.018, Color(0.40, 0.38, 0.36), sides, 4)
	if not spokes:
		kit.turned("gloss", kit.place(at.x, at.y, at.z - 0.02, Vector3(90, 0, 0)), [[0.0, 0.05], [0.10, 0.05], [0.13, 0.02], [r - 0.05, 0.0], [r - 0.05, 0.03], [0.13, 0.05]], 16, color * 0.85)
		return
	var count := 14
	for i in count:
		var turn := TAU * i / count
		kit.rod("gloss", at + Vector3(cos(turn), sin(turn), 0) * 0.10, at + Vector3(cos(turn), sin(turn), 0) * (r - 0.05), 0.020, color, 5)
	kit.turned("gloss", kit.place(at.x, at.y, at.z - 0.07, Vector3(90, 0, 0)), [[0.0, 0.15], [0.10, 0.15], [0.125, 0.07], [0.125, 0.0], [0.0, 0.0]], 14, color)
	# The weight that balances the rods.
	kit.lump("gloss", at + Vector3(0, r * 0.60, 0), Vector3(r * 0.95, r * 0.42, 0.07), color, 12)


# ---------------------------------------------------------------- before the station

## A light two-wheeled carriage for hire, resting on its shafts, its front along +z.
static func tonga(kit: Craft, paint: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.72, 0.62, 0.0)
		kit.ring("painted", at, Vector3.RIGHT, 0.58, 0.032, TEAK * 1.2, 28, 6)
		kit.ring("iron", at, Vector3.RIGHT, 0.612, 0.014, Color.WHITE, 28, 4)
		for i in 12:
			var turn := TAU * i / 12.0
			kit.rod("painted", at + Vector3(0, cos(turn), sin(turn)) * 0.07, at + Vector3(0, cos(turn), sin(turn)) * 0.57, 0.016, paint * 1.3, 5)
		kit.rod("painted", at - Vector3(0.09, 0, 0), at + Vector3(0.09, 0, 0), 0.075, TEAK, 12)
		# The shafts slope down to the ground in front.
		kit.wire("painted", [Vector3(s * 0.50, 0.80, -0.55), Vector3(s * 0.50, 0.70, 0.60), Vector3(s * 0.46, 0.34, 1.70), Vector3(s * 0.40, 0.05, 2.25)], 0.032, TEAK * 1.3, 7)
		kit.box("painted", Vector3(s * 0.60, 1.10, -0.05), Vector3(0.04, 0.34, 1.05), paint, Vector3(4, 0, 0), 0.010)
		for z: float in [-0.52, 0.42]:
			kit.rod("painted", Vector3(s * 0.60, 0.90, z), Vector3(s * 0.62, 2.00, z), 0.018, TEAK, 6)
	kit.rod("iron", Vector3(-0.72, 0.62, 0), Vector3(0.72, 0.62, 0), 0.035)
	kit.box("painted", Vector3(0, 0.86, -0.02), Vector3(1.16, 0.06, 1.30), paint * 0.9, Vector3(4, 0, 0), 0.008)
	# Two seats, back to back.
	kit.box("cloth", Vector3(0, 1.10, 0.26), Vector3(1.10, 0.14, 0.42), Color(0.36, 0.26, 0.14), Vector3.ZERO, 0.05)
	kit.box("cloth", Vector3(0, 1.08, -0.34), Vector3(1.10, 0.14, 0.42), Color(0.36, 0.26, 0.14), Vector3.ZERO, 0.05)
	kit.box("painted", Vector3(0, 1.34, -0.04), Vector3(1.14, 0.40, 0.05), paint * 1.1, Vector3.ZERO, 0.014)
	var rows := []
	for j in 7:
		var u := j / 6.0 * 2.0 - 1.0
		var row := []
		for i in 3:
			row.append(Vector3(u * 0.68, 2.02 + 0.13 * (1.0 - u * u), lerpf(-0.72, 0.64, i / 2.0)))
		rows.append(row)
	kit.sheet("cloth", rows, Color(0.30, 0.275, 0.225), 0.014)
	# A step behind, and a lamp at the side.
	kit.box("iron", Vector3(0, 0.46, -0.78), Vector3(0.40, 0.03, 0.20))
	kit.turned("brassware", Craft.place(0.66, 1.30, 0.50), [[0.05, 0.0], [0.05, 0.13], [0.02, 0.18], [0.0, 0.20]], 10)


## A counter on trestles under a roof of reeds, open towards +z.
static func stall(kit: Craft) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.45, 0.45]:
			kit.rod("bark", Vector3(s * 0.95, 0, z), Vector3(s * 0.95 + kit.rng.randf_range(-0.03, 0.03), 2.12 if z > 0.0 else 1.92, z), 0.035, Color(1.2, 1.15, 1.05), 7)
	kit.box("timber", Vector3(0, 0.76, 0.02), Vector3(1.95, 0.06, 0.74), Color(0.85, 0.8, 0.75))
	kit.box("timber", Vector3(0, 0.40, 0.36), Vector3(1.90, 0.66, 0.03), Color(0.70, 0.66, 0.62))
	kit.box("timber", Vector3(0, 0.30, -0.05), Vector3(1.85, 0.04, 0.60), Color(0.7, 0.66, 0.62))
	var rows := []
	for j in 5:
		var row := []
		for i in 13:
			row.append(Vector3(lerpf(-1.25, 1.25, i / 12.0), lerpf(1.90, 2.20, j / 4.0) + 0.035 * sin(i * 1.7 + j), lerpf(-0.80, 0.85, j / 4.0)))
		rows.append(row)
	kit.sheet("reed", rows, Color(0.80, 0.74, 0.60), 0.05)
