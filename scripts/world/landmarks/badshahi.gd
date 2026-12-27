extends Node3D
## Local +Z faces east and +X north after a +90 degree Y rotation. Origin at the hall facade.
const Kit := preload("res://scripts/core/mesh_kit.gd")
const Solid := preload("res://scripts/world/solid.gd")
const STONE := Color("b96047")
const DARK := Color("783e39")
const SANDSTONE := Color("d3a783")
const WHITE := Color("f5dfba")
const PEACH := Color("d58b69")
const JADE := Color("426362")
var kit := Kit.new(1673)


func box(
	x: float, y: float, z: float, w: float, h: float, d: float, c: Color, wall := false
) -> void:
	var p := Vector3(x, y, z)
	var size := Vector3(w, h, d)
	kit.soft_box("stone", Transform3D(Basis.IDENTITY, p), size, {"edge": 0, "color": c})
	if wall:
		Solid.box(self, p, size)


func lathe(p: Vector3, profile: Array, c: Color, n := 16) -> void:
	kit.turned("stone", Transform3D(Basis.IDENTITY, p), profile, n, c)


# Two skins and a continuous intrados, with raised bands following the cusps.
func arch(x: float, z: float, r: float, peak: float, top: float, depth: float, rot := 0.0) -> void:
	var frame := Transform3D(Basis(Vector3.UP, rot), Vector3(x, 0, z))
	var prev := Vector3.ZERO
	for j in 37:
		var t := (j - 18) / 18.0
		var point := Vector3(
			t * r,
			peak - r * (1.02 - sqrt(1 - absf(t))) - 0.055 * r * absf(sin(PI * 4.5 * (t + 1))),
			0
		)
		if j:
			var dz := Vector3.BACK * depth * 0.5
			kit.quad("stone", frame, [prev - dz, point - dz, point + dz, prev + dz], DARK)
			for side in [-1, 1]:
				var face := frame.translated_local(side * dz)
				kit.quad(
					"stone",
					face,
					[prev, point, Vector3(point.x, top, 0), Vector3(prev.x, top, 0)],
					STONE
				)
				var rise := Vector3.UP * r * 0.08
				kit.quad(
					"stone",
					face.translated_local(Vector3(0, 0, side * 0.015)),
					[prev, point, point + rise, prev + rise],
					WHITE
				)
		prev = point


func dome(x: float, r: float, neck: float, h: float, pin: float) -> void:
	var base := Vector3(x, 15.4, -14)
	lathe(base, [[r, 0], [r, neck - 0.28], [r + 0.24, neck - 0.18], [r + 0.24, neck]], STONE, 48)
	base.y += neck
	lathe(
		base,
		[
			[r, 0],
			[r * 1.05, h * 0.13],
			[r * 1.08, h * 0.28],
			[r * 1.05, h * 0.44],
			[r * 0.95, h * 0.61],
			[r * 0.77, h * 0.75],
			[r * 0.52, h * 0.86],
			[r * 0.23, h * 0.94],
			[0, h]
		],
		WHITE,
		48
	)
	lathe(
		base + Vector3.UP * h,
		[
			[r * 0.24, -0.07 * h],
			[0.6, 0],
			[0.22, 0.17 * pin],
			[0.52, 0.24 * pin],
			[0.2, 0.34 * pin],
			[0.34, 0.45 * pin],
			[0.12, 0.53 * pin],
			[0, pin]
		],
		DARK
	)


func minar(x: float, z: float) -> void:
	var p := Vector3(x, 0, z)
	lathe(
		p,
		[[3.25, 0], [3.25, 2], [2.85, 2.2], [2.05, 45], [2.9, 46], [2.9, 46.6], [0, 46.6]],
		STONE,
		8
	)
	Solid.post(self, p, 3.2, 46)
	for level in [13, 26, 39, 46]:
		var width: float = 3.8 - level * 0.016
		lathe(
			p + Vector3.UP * level,
			[[width - 0.9, -1], [width, -0.15], [width, 0], [width - 0.65, 0.1]],
			WHITE,
			8
		)
	for i in 8:
		var a := i * TAU / 8
		lathe(
			p + Vector3(2 * cos(a), 46.6, 2 * sin(a)),
			[[0.25, 0], [0.18, 3.3], [0.4, 3.6]],
			WHITE,
			8
		)
	lathe(
		p,
		[
			[0, 50],
			[2.8, 50],
			[2.8, 50.4],
			[2.1, 50.5],
			[2, 51.6],
			[1.3, 52.5],
			[0.3, 53.1],
			[0, 53.75]
		],
		WHITE
	)


func vine(x: float, z: float) -> void:
	box(x, 4.8, z, 0.49, 9.6, 0.06, DARK)
	for j in 12:
		var y := 0.4 + j * 0.76
		var p := Vector3(x, y, z + 0.06)
		for petal in 6:
			var a := petal * TAU / 6
			var v := Vector3(cos(a), sin(a), 0)
			var r := Vector3(-v.y, v.x, 0)
			kit.quad(
				"stone",
				Transform3D.IDENTITY,
				[p, p + v * 0.11 - r * 0.05, p + v * 0.22, p + v * 0.11 + r * 0.05],
				WHITE
			)
		box(x, y + 0.38, z + 0.05, 0.028, 0.32, 0.03, WHITE)


func niche() -> void:
	# Recess with faceted plaster lining. Decorative geometry is conjectural.
	box(0, -0.2, -26, 6, 0.4, 3, PEACH, true)
	box(0, 10, -25.9, 6, 0.5, 3, STONE)
	for j in 12:
		var a := (j + 0.5) * PI / 12
		var frame := Transform3D(
			Basis(Vector3.UP, PI / 2 - a), Vector3(-2.98 * cos(a), 4.9, -24.45 - 2.98 * sin(a))
		)
		kit.soft_box("stone", frame, Vector3(0.8, 9.8, 0.14), {"color": WHITE if j % 2 else PEACH})
		Solid.box(self, frame.origin, Vector3(0.8, 9.8, 0.14), PI / 2 - a)
		for y in [-4.5, -2.5, 1.2, 1.5]:
			kit.soft_box(
				"stone",
				frame.translated_local(Vector3(0, y, 0.1)),
				Vector3(0.78, 0.1, 0.1),
				{"color": DARK}
			)


# The outer marble shells remain separate. Fit a circular springing inside each
# rectangular bay, using the same corner rays on both sides of the transition.
func inner_shell(x: float, half_width: float, radius: float, rise: float) -> void:
	var frame := Transform3D(Basis.IDENTITY, Vector3(x, 14.6, -14))
	var previous: Array[Vector3] = []
	for i in 49:
		var a := TAU * i / 48
		var edge := Vector3(half_width * cos(a), 0, 10 * sin(a))
		edge /= maxf(absf(cos(a)), absf(sin(a)))
		var ray := edge.normalized() * radius
		var ring: Array[Vector3] = [
			edge, ray * 1.04, ray * 1.02 + Vector3.DOWN * 0.18, ray, ray + Vector3.UP * 0.32
		]
		for j in range(1, 13):
			var t := j * PI / 24
			ring.append(ray * cos(t) + Vector3.UP * (0.32 + rise * sin(t)))
		if i:
			for j in range(1, ring.size()):
				var tint := SANDSTONE
				if j in [2, 4, 6, 14]:
					tint = WHITE
				elif j in [3, 5, 15]:
					tint = DARK
				elif j >= 16:
					tint = PEACH
				kit.quad("stone", frame, [previous[j - 1], ring[j - 1], ring[j], previous[j]], tint)
		previous = ring


func ribbed_bay(x: float, half_width: float) -> void:
	box(x, 15, -14, half_width * 2, 0.8, 20, DARK)
	var frame := Transform3D(Basis.IDENTITY, Vector3(x, 0, -14))
	var last := Vector3.ZERO
	for i in 17:
		var a := PI * i / 16
		var p := Vector3(-half_width * cos(a), 12.1 + 2.45 * sin(a), 0)
		if i:
			var span := Vector3.BACK * 10
			kit.quad("stone", frame, [last - span, p - span, p + span, last + span], PEACH)
			for end in [-span, span]:
				var high := Vector3(p.x, 14.6, 0)
				var prior := Vector3(last.x, 14.6, 0)
				kit.quad("stone", frame.translated_local(end), [last, p, high, prior], STONE)
			var v := p - last
			var rib := Transform3D(Basis(Vector3.BACK, atan2(v.y, v.x)), (p + last) / 2)
			kit.soft_box(
				"stone", frame * rib, Vector3(v.length() + 0.04, 0.28, 0.46), WHITE_OPTIONS
			)
		last = p


func ceiling() -> void:
	box(0, 15, -2, 84, 0.8, 4, SANDSTONE)
	box(0, 15, -24.75, 84, 0.8, 1.5, DARK)
	for z in [-1.5, -4.0]:
		var prev := Vector3.ZERO
		for i in 9:
			var a := PI * i / 16
			var p := Vector3(0, 13.85 + 0.75 * sin(a), z + signf(z + 2.75) * 0.75 * (cos(a) - 1))
			if i:
				var w := Vector3.RIGHT * 41
				kit.quad("stone", Transform3D.IDENTITY, [prev - w, p - w, p + w, prev + w], WHITE)
			prev = p
	inner_shell(0, 10, 9.25, 9.5)
	for side in [-1, 1]:
		inner_shell(side * 24, 8, 7.3, 7)
		ribbed_bay(side * 13, 3)
		ribbed_bay(side * 37, 5)


func hall() -> void:
	box(0, -0.2, -12.75, 84, 0.4, 25.5, PEACH, true)
	for side in [-1, 1]:
		box(side * 22.5, 7.7, -25, 39, 15.4, 1, STONE, true)
	box(0, 12.6, -25, 6, 5.6, 1, STONE, true)
	niche()
	ceiling()
	for side in [-1, 1]:
		box(side * 41.5, 7.7, -12.75, 1, 15.4, 25.5, STONE, true)
		for z in [-24.5, -0.75]:
			var p := Vector3(41 * side, 0, z)
			lathe(
				p,
				[
					[1.85, 0],
					[1.85, 1],
					[1.57, 1.3],
					[1.42, 18.4],
					[2.04, 19.3],
					[2.04, 19.8],
					[0, 19.8]
				],
				STONE,
				8
			)
			Solid.post(self, p, 1.8, 19)
			for y in [2, 14, 18]:
				lathe(p + Vector3.UP * y, [[1.66, 0], [1.66, 0.22]], WHITE, 8)
		dome(side * 24, 7.85, 2.9, 9.75, 5.79)
		for j in 5:
			var x: float = side * (12.2 + 6.4 * j)
			arch(x, -0.75, 2.32, 7.1, 14.6, 1.5)
			for edge in [-1, 1]:
				box(x + edge * 2.76, 7.3, -0.75, 0.88, 14.6, 1.5, STONE, true)
				box(x + edge * 2.5, 4.1, 0.05, 0.11, 8.2, 0.13, WHITE)
			for y in [8.2, 9.2, 12.9, 14.35]:
				box(x, y, 0.04, 5.92, 0.13, 0.12, WHITE)
			box(x, 11, 0.02, 5.2, 2.84, 0.12, DARK)
			box(x, 11, 0.1, 4.88, 2.48, 0.08, PEACH)
			for k in range(-2, 3):
				kit.soft_box(
					"stone",
					Transform3D(Basis(Vector3.BACK, PI / 4), Vector3(x + k * 0.83, 11, 0.18)),
					Vector3(0.46, 0.46, 0.1),
					WHITE_OPTIONS
				)
		for j in 19:
			var x: float = side * (9.65 + 1.66 * j)
			lathe(
				Vector3(x, 15.4, -0.6), [[0.79, 0], [0.79, 0.85], [0.55, 1.33], [0, 1.85]], STONE, 8
			)
		# Seven connected transverse compartments behind the front aisle.
		for x in [10, 16, 32]:
			for z in [-6, -15, -24]:
				box(side * x, 7.3, z, 1.6, 14.6, 2.4, PEACH, true)
				for y in [0.4, 8.1, 9.0]:
					box(side * x, y, z, 1.8, 0.24, 2.58, WHITE)
			for z in [-10.5, -19.5]:
				arch(side * x, z, 3.3, 11.8, 14.6, 1.6, PI / 2)
		box(side * 7.34, 11.35, -0.5, 3.32, 22.7, 4, STONE, true)
		box(side * 6.05, 9.75, 1.54, 0.25, 19.5, 0.16, WHITE)
		lathe(
			Vector3(side * 8.84, 0, 1.42),
			[[0.65, 0], [0.54, 22.7], [0.95, 23.8], [0, 23.8]],
			DARK,
			8
		)
	arch(0, -0.5, 5.68, 18.1, 22.7, 4)
	for y in [19.5, 21.7]:
		box(0, y, 1.54, 17.2, 0.22, 0.15, WHITE)
	dome(0, 9.91, 4.57, 14.94, 7.32)
	for j in range(-5, 6):
		var x := j * 7.25
		arch(x, -24.26, 3.0, 9.7, 14.6, 0.44)
		if j != 0:
			box(x, 4.9, -24.47, 6, 9.8, 0.08, PEACH)
		for side in [-1, 1]:
			vine(x + side * 3.31, -23.98)
		for edge in [-1, 1]:
			box(x + edge * 3.31, 7.3, -24.26, 0.63, 14.6, 0.44, STONE)
	for j in range(-16, 17):
		box(0, 0.004, -12.5 + j * 0.73, 82, 0.008, 0.037, WHITE)


const WHITE_OPTIONS := {"edge": 0, "color": WHITE}


# Framed panels and blind recesses. The inscription field stays blank pending a period reading.
func recess(x: float, y: float, z: float, r: float, h: float) -> void:
	box(x, y + h * 0.5, z, 2 * r, h, 0.09, DARK)
	var prev := Vector3(-r, h, 0)
	var base := Transform3D(Basis.IDENTITY, Vector3(x, y, z + 0.05))
	for j in range(1, 25):
		var a := j * PI / 24
		var p := Vector3(-r * cos(a), h + r * sin(a) * (1 - 0.085 * absf(sin(5 * a))), 0)
		kit.quad(
			"stone", base, [Vector3(prev.x, h - 0.01, 0), Vector3(p.x, h - 0.01, 0), p, prev], DARK
		)
		var rise := Vector3.UP * 0.13
		kit.quad(
			"stone",
			base.translated_local(Vector3.BACK * 0.02),
			[prev, p, p + rise, prev + rise],
			PEACH
		)
		prev = p
	for s in [-1, 1]:
		box(x + s * (r + 0.06), y + h * 0.5, z + 0.05, 0.12, h, 0.13, PEACH)
		box(x + s * (r + 0.24), y + (h + r) / 2, z + 0.05, 0.09, h + r + 0.4, 0.12, DARK)
	box(x, y - 0.1, z + 0.06, r * 2 + 0.61, 0.18, 0.3, PEACH)


func east_gate() -> void:
	for sign_x in [-1, 1]:
		var x: float = sign_x * 9.33
		for z in [152.25, 169.75]:
			box(x, 8.6, z, 1.68, 17.2, 1.68, STONE)
			for y in [0.44, 9.75, 13.88, 16.94]:
				box(x, y, z, 2.03, 0.24, 2.03, DARK)
			box(x, 17.36, z, 2.36, 0.24, 2.36, PEACH)
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					box(x + 0.65 * sx, 18.16, z + 0.65 * sz, 0.21, 1.42, 0.21, STONE)
			box(x, 18.93, z, 2.26, 0.2, 2.26, STONE)
			lathe(
				Vector3(x, 19, z),
				[[0.74, 0], [0.78, 0.27], [0.6, 0.54], [0.16, 0.82], [0, 1.04]],
				WHITE
			)
		for y in [1.1, 5.36]:
			recess(sign_x * 6.69, y, 170.64, 1.12, 2.22)
		for y in [0.46, 4.98, 9.45, 12.6]:
			box(sign_x * 6.65, y, 170.72, 3.89, 0.16, 0.21, DARK)
		for y in [10.26, 11.56]:
			box(sign_x * 6.65, y, 170.67, 3, 1.06, 0.13, DARK)
			box(sign_x * 6.65, y, 170.76, 2.78, 0.84, 0.1, PEACH)
		for dx in [-0.72, 0.72]:
			recess(sign_x * 6.65 + dx, 13.28, 170.63, 0.49, 1.25)
		for dx in [-0.52, 0.52]:
			box(x + dx, 8.46, 170.71, 0.1, 16.55, 0.15, DARK)
		box(sign_x * 4.59, 8.5, 170.75, 0.42, 17, 0.42, PEACH)
		lathe(
			Vector3(sign_x * 4.59, 17, 170.75),
			[[0.25, 0], [0.19, 1.5], [0.36, 1.78], [0.15, 1.98], [0, 2.47]],
			WHITE
		)
		for j in 12:
			var along: float = sign_x * (13.1 + j * 5.27)
			box(along, 3.86, 161.57, 5.27, 8.3, 0.16, SANDSTONE)
			recess(along, 1.06, 161.73, 1.23, 2.69)
			for y in [0.5, 5.76, 7.46]:
				box(along, y, 161.76, 5.27, 0.15, 0.18, PEACH)
			for off in [-1.75, 0, 1.75]:
				lathe(
					Vector3(along + off, 8, 161),
					[[0.7, 0], [0.74, 0.58], [0.46, 0.97], [0, 1.2]],
					SANDSTONE,
					8
				)
	for y in [10.5, 11.65, 14.8, 16.02]:
		box(0, y, 170.73, 8.8, 0.17, 0.2, DARK)
	for i in range(-3, 4):
		recess(i * 1.14, 16.34, 170.69, 0.39, 1.04)
		lathe(Vector3(i * 1.14, 18.03, 170.72), [[0.42, 0], [0.42, 0.4], [0, 0.87]], STONE, 8)
	for x in [-3.1, 3.1]:
		kit.soft_box(
			"stone",
			Transform3D(Basis(Vector3.BACK, PI / 4), Vector3(x, 13.22, 170.75)),
			Vector3(0.75, 0.75, 0.22),
			WHITE_OPTIONS
		)
	box(0, 13.22, 170.67, 4.7, 1.17, 0.2, PEACH)
	box(0, 18.02, 170.76, 8.8, 0.14, 0.58, DARK)


# Latif, Lahore (1892), p. 113 locates the ablution reservoir. The dimensions
# follow the secondary measurement table. Coping and waterline are estimates.
const CENTRE := 80.5
const HALF_TANK := 25 * 0.3048
const DEPTH := 3 * 0.3048


func reservoir() -> void:
	var r := HALF_TANK
	var span := CENTRE - r
	var offset := r + span / 2
	for side in [-1, 1]:
		box(0, -0.25, CENTRE + side * offset, 161, 0.5, span, STONE, true)
		box(side * offset, -0.25, CENTRE, span, 0.5, 2 * r, STONE, true)
		box(0, -DEPTH / 2, CENTRE + side * (r + 0.12), 2 * r + 0.48, DEPTH, 0.24, SANDSTONE)
		box(side * (r + 0.12), -DEPTH / 2, CENTRE, 0.24, DEPTH, 2 * r, SANDSTONE)
		for i in 16:
			var u := (i - 7.5) * (2 * r / 16)
			var tint := WHITE.lerp(SANDSTONE, 0.12 * (i % 3))
			box(u, 0.085, CENTRE + side * (r + 0.28), 2 * r / 16 - 0.014, 0.17, 0.56, tint)
			box(side * (r + 0.28), 0.085, CENTRE + u, 0.56, 0.17, 2 * r / 16 - 0.014, tint)
		for corner in [-1, 1]:
			box(side * (r + 0.28), 0.085, CENTRE + corner * (r + 0.28), 0.56, 0.17, 0.56, WHITE)
	box(0, -DEPTH - 0.05, CENTRE, 2 * r, 0.1, 2 * r, JADE, true)
	# A feet-only boundary avoids stepping into the water. Sight lines stay open.
	Solid.box(
		self, Vector3(0, 0.6, CENTRE), Vector3(2 * r + 1.12, 1.2, 2 * r + 1.12), 0, Solid.Layer.EDGE
	)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2 * r, 2 * r)
	water.mesh = plane
	water.position = Vector3(0, -0.115, CENTRE)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://shaders/badshahi_water.gdshader")
	water.material_override = finish
	add_child(water)


func court() -> void:
	east_gate()
	_finish_part("Gate")
	reservoir()
	var span := CENTRE - HALF_TANK
	for i in 81:
		var x := i * 2.0 - 80
		var z := i * 2.0
		if absf(z - CENTRE) > HALF_TANK:
			box(0, 0.003, z, 161, 0.006, 0.036, DARK)
		else:
			for side in [-1, 1]:
				box(side * (HALF_TANK + span / 2), 0.003, z, span, 0.006, 0.036, DARK)
		if absf(x) > HALF_TANK:
			box(x, 0.004, CENTRE, 0.04, 0.008, 161, DARK)
		else:
			for side in [-1, 1]:
				box(x, 0.004, CENTRE + side * (HALF_TANK + span / 2), 0.04, 0.008, span, DARK)
	_finish_part("Court")
	for side in [-1, 1]:
		minar(side * 80, 0)
		minar(side * 80, 161)
		box(side * 80, 4, 80.5, 1, 8, 161, STONE, true)
		box(side * 61, 4, -0.5, 38, 8, 1, STONE, true)
		box(side * 45, 4, 161, 70, 8, 1, STONE, true)
		box(side * 77, 7.8, 80.5, 6, 0.4, 161, DARK)
		for j in 23:
			box(side * 74.5, 3.8, 3.5 + j * 7, 1, 7.6, 1, PEACH, true)
			box(side * 74.5, 6.5, 3.5 + j * 7, 1.55, 0.4, 1.55, WHITE)
		_finish_part("NorthArcade" if side > 0 else "SouthArcade")
	for side in [-1, 1]:
		box(side * 4.06, 9, 161, 1.56, 18, 19.15, STONE, true)
		box(side * 7.5, 7.8, 161, 5.32, 15.6, 19.15, STONE, true)
		for z in [151.4, 170.6]:
			box(side * 3.58, 5.8, z, 0.22, 11.6, 0.2, WHITE)
	arch(0, 161, 3.28, 9.91, 18, 19.15)
	box(0, -0.2, 165.8, 20.3, 0.4, 9.6, STONE, true)
	for i in 22:
		box(0, -0.17 * i - 0.26, 170.8 + 0.4 * i, 20.3, 0.18, 0.4, PEACH)
	# Continuous inclined collision under the visible stair treads.
	var ramp := Solid.box(self, Vector3(0, -2.0, 174.95), Vector3(20.3, 0.26, 9.6))
	ramp.rotation.x = atan(0.17 / 0.4)
	box(0, -3.94, 187, 40, 0.4, 16.4, PEACH, true)


func _ready() -> void:
	hall()
	_finish_part("PrayerHall")
	court()
	_finish_part("EastApproach")
	kit = null


func _finish_part(title: String) -> void:
	var model := MeshInstance3D.new()
	model.name = title
	model.mesh = kit.meshes()["stone"]
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	model.material_override = finish
	add_child(model)
	kit = Kit.new(1673)
