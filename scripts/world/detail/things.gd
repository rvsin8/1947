extends RefCounted
## Things people use every day, shaped with Craft. Each one stands at the origin of wherever the kit has
## been put with set_at(), on y = 0, and faces +z. Colours are linear light.

const Craft := preload("res://scripts/world/detail/craft.gd")

const DARK_WOOD := Color(0.62, 0.58, 0.54)
const TURMERIC := Color(0.62, 0.335, 0.030)
const CHILLI := Color(0.330, 0.030, 0.014)
const INDIGO := Color(0.022, 0.040, 0.145)
const MADDER := Color(0.255, 0.036, 0.022)
const LEAF := Color(0.075, 0.130, 0.040)
const UNDYED := Color(0.52, 0.45, 0.33)


# ---------------------------------------------------------------- water and fire

## A cast-iron hand pump on a small brick apron, with a bucket under its spout.
static func pump(kit: Craft) -> void:
	for i in 6:
		for j in 6:
			if (i in [0, 5]) and (j in [0, 5]):
				continue
			kit.box("band", Vector3((i - 2.5) * 0.128, 0.052, (j - 2.0) * 0.128), Vector3(0.121, 0.035, 0.121), kit.vary(0.16), Vector3(kit.rng.randf_range(-1.5, 1.5), kit.rng.randf_range(-2, 2), kit.rng.randf_range(-1.5, 1.5)), 0.010)
	var paint := Color(0.055, 0.110, 0.072)
	kit.turned("gloss", Craft.place(0, 0.06, 0), [[0.0, 0.0], [0.105, 0.0], [0.108, 0.018], [0.060, 0.030], [0.048, 0.060], [0.046, 0.40], [0.058, 0.415], [0.060, 0.435], [0.066, 0.450], [0.066, 0.690],
			[0.084, 0.700], [0.086, 0.722], [0.062, 0.734], [0.030, 0.770], [0.0, 0.775]], 18, paint)
	for i in 4:
		var turn := TAU * (i + 0.5) / 4.0
		kit.lump("rust", Vector3(cos(turn) * 0.086, 0.083, sin(turn) * 0.086), Vector3(0.022, 0.016, 0.022), Color.WHITE, 6)
	kit.pole("gloss", [Vector3(0, 0.62, 0.05), Vector3(0, 0.63, 0.13), Vector3(0, 0.605, 0.20), Vector3(0, 0.545, 0.225)], [0.030, 0.027, 0.026, 0.029], 12, paint)
	# The lever, worn bright where the hands go.
	kit.box("gloss", Vector3(0, 0.84, -0.055), Vector3(0.036, 0.17, 0.030), paint)
	kit.pole("gloss", [Vector3(0, 0.80, 0.02), Vector3(0, 0.915, -0.055), Vector3(0, 0.90, -0.22), Vector3(0, 0.72, -0.40), Vector3(0, 0.52, -0.47)], [0.012, 0.018, 0.017, 0.014, 0.013], 9, paint)
	kit.pole("metal", [Vector3(0, 0.52, -0.47), Vector3(0, 0.41, -0.495)], [0.0145, 0.0165], 9, Color(0.42, 0.40, 0.37))
	kit.rod("metal", Vector3(0, 0.77, 0.02), Vector3(0, 0.82, 0.02), 0.008, Color(0.35, 0.33, 0.30))
	kit.set_at(Craft.place(0.0, 0.07, 0.235), func() -> void: bucket(kit))


static func bucket(kit: Craft) -> void:
	kit.turned("metal", Transform3D.IDENTITY, [[0.0, 0.004], [0.094, 0.0], [0.097, 0.012], [0.128, 0.225], [0.134, 0.230], [0.131, 0.237], [0.124, 0.230], [0.110, 0.13], [0.0, 0.13]], 22, Color(0.19, 0.195, 0.19))
	for y: float in [0.055, 0.19]:
		kit.ring("metal", Vector3(0, y, 0), Vector3.UP, 0.097 + 0.031 * y / 0.225 + 0.002, 0.003, Color(0.16, 0.165, 0.16), 22, 4)
	var bow := []
	for i in 11:
		var turn := PI * i / 10.0
		bow.append(Vector3(cos(turn) * 0.133, 0.222 + sin(turn) * 0.035, sin(turn) * 0.128))
	kit.wire("metal", bow, 0.0035, Color(0.13, 0.13, 0.125), 5)
	kit.turned("gloss", Craft.place(0, 0.165, 0), [[0.116, 0.0], [0.0, 0.0]], 20, Color(0.040, 0.044, 0.040))


## A low mud stove, open in front, with a pot on it. Without `lit` its ashes are grey and cold.
static func stove(kit: Craft, lit: bool) -> void:
	for level in 3:
		var y := 0.055 + level * 0.075
		var path := []
		var fat := []
		for i in 13:
			var turn := lerpf(-0.30, PI + 0.30, i / 12.0)
			path.append(Vector3(cos(turn) * 0.215, y, -0.04 - sin(turn) * 0.215 if i > 0 and i < 12 else 0.10))
			fat.append((0.084 - level * 0.006) * (1.0 + 0.06 * sin(i * 2.3 + level)))
		kit.pole("parapet", path, fat, 9, Color(0.92, 0.88, 0.84))
	for turn: float in [0.35, PI * 0.5, PI - 0.35]:
		kit.lump("parapet", Vector3(cos(turn) * 0.20, 0.285, -0.04 - sin(turn) * 0.20), Vector3(0.10, 0.075, 0.10), Color(0.72, 0.68, 0.64), 10, 0.05)
	kit.lump("heap", Vector3(0, 0.02, 0.05), Vector3(0.34, 0.075, 0.42), Color(0.55, 0.54, 0.53), 14, 0.10)
	for i in 5:
		var turn := -0.35 + i * 0.17
		var reach := 0.42 + 0.10 * (i % 3)
		var from := Vector3(sin(turn) * 0.05, 0.065 + 0.012 * (i % 2), -0.02)
		var to := from + Vector3(sin(turn) * reach, -0.01, cos(turn) * reach)
		kit.pole("twig", [from.lerp(to, 0.18), from.lerp(to, 0.6), to], [0.016, 0.019, 0.017], 6, kit.vary(0.2, Color(0.72, 0.66, 0.58)))
		kit.pole("matt", [from, from.lerp(to, 0.2)], [0.011, 0.0165], 6, Color(0.030, 0.027, 0.025))
		if lit:
			kit.lump("embers", from + Vector3(0, 0.012, 0.015), Vector3(0.05, 0.03, 0.06), Color.WHITE, 6, 0.2)


## A round-bellied cooking pot, black below from the fire.
static func pot(kit: Craft, k := 1.0, stuff := "brassware", lid := true) -> void:
	kit.set_at(Craft.place(0, 0, 0, Vector3.ZERO, k), func() -> void:
		kit.turned("matt", Transform3D.IDENTITY, [[0.0, 0.0], [0.07, 0.004], [0.118, 0.034], [0.139, 0.080]], 22, Color(0.040, 0.035, 0.031))
		kit.turned(stuff, Transform3D.IDENTITY, [[0.139, 0.079], [0.140, 0.115], [0.122, 0.160], [0.102, 0.180], [0.104, 0.192], [0.128, 0.202], [0.127, 0.207], [0.100, 0.199], [0.095, 0.180], [0.110, 0.15], [0.0, 0.12]], 22, Color(0.9, 0.88, 0.84))
		if lid:
			kit.turned(stuff, Craft.place(0, 0.205, 0), [[0.120, 0.0], [0.122, 0.006], [0.06, 0.018], [0.015, 0.022], [0.012, 0.034], [0.018, 0.042], [0.0, 0.048]], 20, Color(0.85, 0.82, 0.78)))


static func griddle(kit: Craft) -> void:
	kit.turned("rust", Transform3D.IDENTITY, [[0.0, 0.0], [0.09, 0.004], [0.150, 0.022], [0.153, 0.027], [0.09, 0.010], [0.0, 0.006]], 24, Color(0.24, 0.23, 0.22))


static func tumbler(kit: Craft, tall := 0.115) -> void:
	# Rubbed brass brightens towards the rolled lip. Shade the empty well
	# separately so an offered cup still reads as empty against a sunlit wall.
	var foot := Color(0.59, 0.46, 0.32)
	var rubbed := Color(1.20, 1.09, 0.85)
	var lip := Color(1.40, 1.32, 1.08)
	var inner := Color(0.37, 0.30, 0.24)
	kit.turned("brassware", Transform3D.IDENTITY, [
		[0.0, 0.0, foot], [0.026, 0.0, foot], [0.028, 0.006, foot],
		[0.033, tall * 0.54, rubbed], [0.037, tall, rubbed],
		[0.040, tall + 0.002, lip], [0.036, tall + 0.003, lip],
		[0.035, tall * 0.88, inner], [0.026, 0.03, inner], [0.0, 0.02, inner]
	], 16)


static func bowl(kit: Craft, r: float, stuff := "brassware", color := Color.WHITE) -> void:
	kit.turned(stuff, Transform3D.IDENTITY, [[0.0, 0.0], [r * 0.5, 0.0], [r * 0.80, r * 0.20], [r * 0.98, r * 0.55], [r * 1.02, r * 0.57], [r * 0.93, r * 0.55], [r * 0.7, r * 0.2], [0.0, r * 0.10]], 20, color)


## A tray or plate, lying flat.
static func plate(kit: Craft, r: float, stuff := "brassware", color := Color.WHITE) -> void:
	kit.turned(stuff, Transform3D.IDENTITY, [[0.0, 0.0], [r * 0.90, 0.0], [r, 0.024], [r * 1.02, 0.026], [r * 0.98, 0.020], [r * 0.88, 0.006], [0.0, 0.005]], 26, color)


## Two round millstones, one turning on the other, with flour round them and a peg to turn it by.
static func quern(kit: Craft, runner: Craft = null) -> void:
	kit.turned("parapet", Transform3D.IDENTITY, [[.33,0],[.315,.05],[.299,.082],[.283,.088],[.266,.083],[.25,.04],[0.,.04]], 36, Color(.83,.76,.68))
	kit.turned("stone", Craft.place(0, 0.05, 0), [[0.215, 0.0], [0.218, 0.075], [0.205, 0.088], [0.0, 0.090]], 26, Color(0.40, 0.40, 0.41))
	# A working quern needs its top stone and peg on one movable axis.
	if runner == null:
		runner = kit
	runner.turned("stone", Craft.place(0, 0.146, 0, Vector3(0.8, 0, 0.5)), [[0.0, 0.0], [0.205, 0.0], [0.213, 0.012], [0.208, 0.068], [0.190, 0.080], [0.05, 0.086], [0.034, 0.075], [0.030, 0.02], [0.0, 0.02]], 26, Color(0.47, 0.46, 0.45))
	runner.pole("timber", [Vector3(0.155, 0.20, 0.03), Vector3(0.158, 0.36, 0.03)], [0.015, 0.017], 9)
	if runner == kit:
		meal(kit)


## A bank of flour between the rim and the lower stone. The crest is
## uneven, and steepest where it has fallen in the same place twice.
static func meal(kit: Craft) -> void:
	var lines := []
	for j in 7:
		var line := []
		var across := float(j)/6.
		for i in 75:
			var a := TAU*(i%74)/74.
			var top := .53+.24*sin(3.*a)+.13*sin(7.*a+.3)+.14*sin(16.*a)
			var r := lerpf(.255+.004*sin(8.*a),.212,across)
			var y := .038+(.029+.02*top)*sin(across*PI*.641)
			y += .0025*sin(26.*a+j*1.07)*smoothstep(.0,.31,across)
			line.append(Vector3(cos(a)*r,y,sin(a)*r))
		lines.append(line)
	kit.sheet("heap",lines,Color(.69,.58,.427))


# ---------------------------------------------------------------- baskets, brooms, trays

## A woven basket, `r` wide at the rim. What fills it is up to whoever puts it there.
static func basket(kit: Craft, r: float, tall: float, color := Color.WHITE) -> void:
	kit.turned("cane", Transform3D.IDENTITY, [[0.0, 0.0], [r * 0.70, 0.0], [r * 0.80, tall * 0.18], [r * 0.95, tall * 0.65], [r * 0.97, tall], [r * 0.93, tall], [r * 0.90, tall * 0.62], [r * 0.72, tall * 0.12], [0.0, tall * 0.10]], 22, color)
	# The rim is wound round with cane, the sides ribbed.
	for i in 30:
		var turn := TAU * i / 30.0
		var way := Vector3(cos(turn), 0, sin(turn))
		var next := Vector3(cos(turn + 0.17), 0, sin(turn + 0.17))
		kit.pole("reed", [way * r * 0.915 + Vector3(0, tall - 0.012, 0), way.lerp(next, 0.5) * r * 0.955 + Vector3(0, tall + 0.010, 0), next * r * 1.0 + Vector3(0, tall - 0.012, 0)], [0.0065, 0.0075, 0.0065], 5, color * kit.vary(0.2))
	for i in 18:
		var turn := TAU * i / 18.0
		var way := Vector3(cos(turn), 0, sin(turn))
		kit.wire("reed", [way * r * 0.715, way * r * 0.815 + Vector3(0, tall * 0.18, 0), way * r * 0.965 + Vector3(0, tall * 0.65, 0), way * r * 0.982 + Vector3(0, tall * 0.97, 0)], 0.0045, color * kit.vary(0.2), 4)


## Round things heaped up in a basket or a tray `r` wide.
static func heaped(kit: Craft, r: float, y: float, one: float, count: int, color: Color, kind := "matt", flat := 0.9) -> void:
	for i in count:
		var turn := i * 2.399
		var out := sqrt((i + 0.5) / count)
		var at := Vector3(cos(turn) * out * r, y + (1.0 - out * out) * r * 0.42, sin(turn) * out * r)
		kit.lump(kind, at, Vector3(one, one * flat, one) * kit.rng.randf_range(0.85, 1.15), color * kit.vary(0.22), 8, 0.05)


## A smooth heap of something ground fine.
static func heap(kit: Craft, r: float, tall: float, color: Color) -> void:
	kit.turned("heap", Transform3D.IDENTITY, [[r, 0.0], [r * 0.86, tall * 0.13], [r * 0.52, tall * 0.55], [r * 0.20, tall * 0.92], [0.0, tall]], 20, color)


## A broom of split reeds, standing on its handle's end or lying, its handle along +y.
static func broom(kit: Craft, long := 1.05) -> void:
	for i in 40:
		var turn := i * 2.399
		var out := sqrt((i + 0.5) / 40.0)
		var spread := Vector3(cos(turn) * out * 0.115, 0, sin(turn) * out * 0.040)
		var tight := Vector3(cos(turn) * out * 0.022, 0, sin(turn) * out * 0.022)
		var low := kit.rng.randf_range(0.0, 0.07)
		var hue := kit.vary(0.24, Color(0.98, 0.90, 0.74))
		kit.pole("reed", [spread * 1.06 + Vector3(0, low, 0), spread * 0.62 + Vector3(0, long * 0.33, 0), tight + Vector3(0, long * 0.62, 0), tight * 0.9 + Vector3(0, long - low * 0.4, 0)], [0.0022, 0.0036, 0.0042, 0.0038], 4, hue)
	for y: float in [0.60, 0.66, 0.90]:
		for k in 3:
			kit.ring("rope", Vector3(0, long * y + k * 0.010, 0), Vector3.UP, 0.028, 0.0062, Color(0.8, 0.72, 0.62), 12, 5)


## A winnowing tray of reeds: flat, open in front, its rim along the back and the sides.
static func winnowing_tray(kit: Craft) -> void:
	for i in 34:
		var x := (i - 16.5) * 0.0128
		kit.box("reed", Vector3(x, 0.006 + 0.022 * pow(absf(x) / 0.22, 3.0), 0), Vector3(0.0115, 0.006, 0.40), kit.vary(0.22, Color(1.02, 0.95, 0.80)), Vector3.ZERO, 0.0)
	for z: float in [-0.13, -0.02, 0.09, 0.18]:
		kit.box("cane", Vector3(0, 0.012, z), Vector3(0.40, 0.004, 0.012), Color(0.75, 0.62, 0.45), Vector3.ZERO, 0.0)
	kit.wire("reed", [Vector3(0.225, 0.035, 0.20), Vector3(0.225, 0.062, -0.10), Vector3(0.18, 0.082, -0.205), Vector3(0, 0.088, -0.215), Vector3(-0.18, 0.082, -0.205), Vector3(-0.225, 0.062, -0.10), Vector3(-0.225, 0.035, 0.20)], 0.012, Color(0.80, 0.70, 0.55), 6)
	kit.wire("reed", [Vector3(0.222, 0.015, 0.20), Vector3(0.222, 0.030, -0.10), Vector3(0.178, 0.042, -0.200), Vector3(0, 0.045, -0.210), Vector3(-0.178, 0.042, -0.200), Vector3(-0.222, 0.030, -0.10), Vector3(-0.222, 0.015, 0.20)], 0.020, Color(0.92, 0.82, 0.64), 6)


# ---------------------------------------------------------------- work

## A spinning wheel, its long side along x: the wheel on two posts at one end, the spindle at the other.
static func spinning_wheel(kit: Craft) -> void:
	kit.box("timber", Vector3(0, 0.055, 0), Vector3(0.96, 0.045, 0.085), DARK_WOOD, Vector3.ZERO, 0.010)
	for x: float in [-0.44, 0.42]:
		kit.turned("timber", Craft.place(x, 0.035, 0.0, Vector3(90, 0, 0)).translated_local(Vector3(0, -0.22 if x > 0.0 else -0.15, 0)), [[0.0, 0.0], [0.024, 0.0], [0.030, 0.03], [0.022, 0.07], [0.026, 0.15 if x < 0.0 else 0.22], [0.022, 0.24 if x < 0.0 else 0.38], [0.030, 0.27 if x < 0.0 else 0.41], [0.024, 0.30 if x < 0.0 else 0.44], [0.0, 0.30 if x < 0.0 else 0.44]], 12, DARK_WOOD)
	var hub := Vector3(0.27, 0.36, 0)
	for z: float in [-0.115, 0.115]:
		kit.turned("timber", Craft.place(0.27, 0.06, z), [[0.0, 0.0], [0.030, 0.0], [0.024, 0.05], [0.030, 0.10], [0.020, 0.17], [0.030, 0.26], [0.032, 0.32], [0.020, 0.355], [0.024, 0.385], [0.0, 0.40]], 12, DARK_WOOD * 1.1)
	kit.box("timber", Vector3(0.27, 0.075, 0), Vector3(0.07, 0.04, 0.29), DARK_WOOD, Vector3.ZERO, 0.008)
	kit.rod("rust", hub - Vector3(0, 0, 0.13), hub + Vector3(0, 0, 0.19), 0.008)
	kit.rod("rust", hub + Vector3(0, 0, 0.185), hub + Vector3(0.07, -0.06, 0.185), 0.007)
	kit.pole("timber", [hub + Vector3(0.07, -0.06, 0.18), hub + Vector3(0.07, -0.06, 0.27)], [0.012, 0.015], 8)
	# Two stars of flat spokes, laced to each other from tip to tip.
	var tips := []
	for i in 8:
		var turn := TAU * i / 8.0
		for s: float in [-1.0, 1.0]:
			var skew := turn + (0.0 if s < 0.0 else TAU / 16.0)
			var way := Vector3(cos(skew), sin(skew), 0)
			if i < 4:
				kit.soft_box("timber", Transform3D(Basis(Vector3.BACK, skew), hub + Vector3(0, 0, s * 0.055)), Vector3(0.53, 0.045, 0.011), {"edge": 0.004, "color": DARK_WOOD * 1.25, "grain": Vector3.RIGHT})
			tips.append(hub + way * 0.268 + Vector3(0, 0, s * 0.055))
	for i in tips.size():
		kit.rod("rope", tips[i], tips[(i + 1) % tips.size()], 0.0028, Color(1.1, 1.0, 0.85), 4)
	kit.turned("timber", Craft.place(0.27, 0.36, -0.07, Vector3(90, 0, 0)), [[0.0, 0.0], [0.030, 0.0], [0.036, 0.03], [0.026, 0.07], [0.036, 0.11], [0.030, 0.14], [0.0, 0.14]], 14, DARK_WOOD)
	for z: float in [-0.05, 0.05]:
		kit.box("timber", Vector3(-0.42, 0.135, z), Vector3(0.022, 0.15, 0.018), DARK_WOOD)
	kit.pole("rust", [Vector3(-0.42, 0.19, -0.09), Vector3(-0.42, 0.19, 0.24)], [0.005, 0.002], 6)
	kit.turned("yarn", Craft.place(-0.42, 0.19, 0.10, Vector3(90, 0, 0)), [[0.0, 0.0], [0.010, 0.0], [0.026, 0.03], [0.020, 0.075], [0.004, 0.105], [0.0, 0.105]], 12, UNDYED)
	for s: float in [-1.0, 1.0]:
		kit.rod("rope", Vector3(-0.42, 0.19 + s * 0.010, 0.0), hub + Vector3(-0.05, s * 0.262, 0), 0.0020, Color(1.2, 1.1, 0.95), 3)


## A skein of yarn thrown over a pole at the origin that runs along x, hanging `long` metres down.
static func skein(kit: Craft, color: Color, long := 0.78) -> void:
	var twist := kit.rng.randf_range(-0.5, 0.5)
	var threads := 7 if kit.coarse else 13
	var steps := 9 if kit.coarse else 15
	for i in threads:
		var u := (float(i) / (threads - 1) - 0.5)
		var x := u * 0.115
		var drop := long * kit.rng.randf_range(0.965, 1.0)
		var path := []
		for k in steps:
			var v := float(k) / (steps - 1)
			var turn := v * TAU
			# An endless loop: down the front, up the back.
			var deep := (1.0 - cos(turn)) * 0.5
			var side := sin(turn)
			var gather := 1.0 - 0.45 * sin(PI * minf(deep * 1.1, 1.0))
			path.append(Vector3(x * gather + 0.02 * sin(deep * 3.0 + twist * 4.0) * deep + twist * 0.04 * side * deep, 0.028 - deep * (drop + 0.028), signf(side) * pow(absf(side), 0.6) * (0.034 + 0.010 * absf(u)) + 0.006 * sin(i * 2.1 + deep * 5.0)))
		kit.wire("yarn", path, 0.0092 if not kit.coarse else 0.0150, color * kit.vary(0.18), 5)


# ---------------------------------------------------------------- a bicycle

## A roadster leaning over to -z by `lean` degrees; its long side along x, the front at +x.
static func bicycle(kit: Craft, lean := 9.0) -> void:
	var black := Color(0.020, 0.022, 0.021)
	var steel := Color(0.27, 0.265, 0.25)
	kit.set_at(Craft.place(0, 0, 0, Vector3(-lean, 0, 0)), func() -> void:
		var back := Vector3(-0.56, 0.352, 0)
		var fore := Vector3(0.56, 0.352, 0)
		var crank := Vector3(-0.09, 0.30, 0)
		var seat := Vector3(-0.27, 0.80, 0)
		var head := Vector3(0.36, 0.86, 0)
		var neck := Vector3(0.405, 0.71, 0)
		for hub: Vector3 in [back, fore]:
			kit.ring("matt", hub, Vector3.BACK, 0.332, 0.0195, Color(0.028, 0.026, 0.024), 40, 8)
			kit.ring("metal", hub, Vector3.BACK, 0.309, 0.0095, steel, 40, 6)
			kit.rod("metal", hub - Vector3(0, 0, 0.055), hub + Vector3(0, 0, 0.055), 0.017, steel, 10)
			for i in 32:
				var turn := TAU * i / 32.0
				var s := 1.0 if i % 2 == 0 else -1.0
				var off := turn + (0.42 if i % 4 < 2 else -0.42)
				kit.rod("metal", hub + Vector3(cos(off) * 0.016, sin(off) * 0.016, s * 0.034), hub + Vector3(cos(turn), sin(turn), 0) * 0.305, 0.0013, steel * 1.2, 3)
			# Mudguards.
			var rows := []
			for i in 17:
				var turn := lerpf(0.35, 2.75, i / 16.0) if hub == back else lerpf(0.55, 2.55, i / 16.0)
				var way := Vector3(-cos(turn), sin(turn), 0) if hub == back else Vector3(cos(turn), sin(turn), 0)
				rows.append([hub + way * 0.362 + Vector3(0, 0, -0.030), hub + way * 0.374, hub + way * 0.362 + Vector3(0, 0, 0.030)])
			kit.sheet("gloss", rows, black, 0.002)
		for tube: Array in [[seat, head + Vector3(0.0, -0.03, 0), 0.0145], [crank, neck, 0.0155], [crank, seat, 0.0145], [head + Vector3(-0.012, 0.03, 0), neck + Vector3(0.012, -0.03, 0), 0.019]]:
			kit.rod("gloss", tube[0], tube[1], tube[2], black, 10)
		for s: float in [-1.0, 1.0]:
			kit.rod("gloss", crank + Vector3(-0.02, 0, s * 0.028), back + Vector3(0, 0, s * 0.052), 0.0095, black, 8)
			kit.rod("gloss", seat + Vector3(0, -0.05, s * 0.018), back + Vector3(0, 0, s * 0.052), 0.0085, black, 8)
			kit.wire("gloss", [neck + Vector3(0.01, -0.03, s * 0.022), neck + Vector3(0.05, -0.14, s * 0.046), fore + Vector3(-0.03, 0.08, s * 0.050), fore + Vector3(0, 0, s * 0.050)], 0.0115, black, 8)
			# Handlebar, grips and the rods of the brakes.
			kit.wire("metal", [head + Vector3(0.0, 0.12, 0), head + Vector3(0.03, 0.125, s * 0.10), head + Vector3(-0.01, 0.13, s * 0.22), head + Vector3(-0.13, 0.12, s * 0.265), head + Vector3(-0.21, 0.11, s * 0.27)], 0.0105, steel, 8)
			kit.rod("matt", head + Vector3(-0.13, 0.12, s * 0.265), head + Vector3(-0.235, 0.107, s * 0.272), 0.0155, Color(0.06, 0.035, 0.022), 9)
			kit.wire("metal", [head + Vector3(-0.17, 0.088, s * 0.262), head + Vector3(-0.02, 0.092, s * 0.215), head + Vector3(0.03, 0.090, s * 0.05)], 0.004, steel, 5)
			kit.rod("metal", crank + Vector3(0, 0, s * 0.055), crank + Vector3(-s * 0.10, -s * 0.13, s * 0.070), 0.009, steel, 7)
			kit.box("matt", crank + Vector3(-s * 0.10, -s * 0.13, s * 0.118), Vector3(0.085, 0.020, 0.075), black)
			# The stand and the carrier.
			kit.rod("rust", back + Vector3(0, 0, s * 0.062), back + Vector3(-0.09, -0.335, s * 0.095), 0.007)
			kit.rod("gloss", back + Vector3(0, 0, s * 0.056), back + Vector3(-0.10, 0.40, s * 0.062), 0.0055, black)
			kit.wire("gloss", [seat + Vector3(0.0, -0.035, s * 0.020), seat + Vector3(-0.14, -0.045, s * 0.062), back + Vector3(-0.17, 0.405, s * 0.062)], 0.0055, black)
		for x: float in [-0.12, 0.0, 0.10]:
			kit.rod("gloss", back + Vector3(x, 0.404, -0.062), back + Vector3(x, 0.404, 0.062), 0.0045, black)
		kit.rod("metal", head + Vector3(-0.012, 0.02, 0), head + Vector3(-0.004, 0.125, 0), 0.012, steel, 8)
		kit.rod("metal", crank + Vector3(0, 0, -0.06), crank + Vector3(0, 0, 0.06), 0.016, steel, 9)
		kit.rod("metal", seat, seat + Vector3(-0.022, 0.085, 0), 0.0125, steel, 8)
		# Saddle: broad behind, narrow in front, on springs.
		kit.pole("matt", [seat + Vector3(-0.165, 0.128, 0), seat + Vector3(-0.12, 0.137, 0), seat + Vector3(-0.02, 0.127, 0), seat + Vector3(0.08, 0.122, 0), seat + Vector3(0.14, 0.112, 0)], [0.036, 0.078, 0.048, 0.024, 0.016], 12, Color(0.080, 0.036, 0.018))
		for s: float in [-1.0, 1.0]:
			for k in 4:
				kit.ring("metal", seat + Vector3(-0.115, 0.055 + k * 0.012, s * 0.045), Vector3.UP, 0.016, 0.0028, steel, 10, 4)
		# Chain case.
		kit.pole("gloss", [crank + Vector3(0.09, 0.0, 0.045), crank + Vector3(0.0, 0.005, 0.045), back + Vector3(0.05, 0.0, 0.045), back + Vector3(-0.05, 0.0, 0.045)], [0.030, 0.092, 0.058, 0.020], 12, black)
		# A lamp in front, a bell.
		kit.turned("metal", Transform3D(Basis(Vector3.BACK, -PI * 0.5), head + Vector3(0.055, 0.045, 0)), [[0.0, 0.0], [0.028, 0.004], [0.042, 0.035], [0.047, 0.07], [0.043, 0.074], [0.0, 0.062]], 16, steel)
		kit.lump("metal", head + Vector3(0.0, 0.150, -0.10), Vector3(0.052, 0.034, 0.052), steel * 1.3, 12))


# ---------------------------------------------------------------- the shop

## A glass jar with a tin lid, `full` of something (0..1).
static func jar(kit: Craft, r: float, tall: float, color: Color, one := 0.022, full := 0.72) -> void:
	var levels := maxi(int(tall * full / (one * 0.85)), 2)
	for level in levels:
		for i in 12:
			var turn := TAU * (i + 0.5 * (level % 2)) / 12.0
			kit.lump("gloss", Vector3(cos(turn) * (r - one * 0.62), 0.012 + (level + 0.5) * one * 0.85, sin(turn) * (r - one * 0.62)), Vector3.ONE * one * kit.rng.randf_range(0.92, 1.12), color * kit.vary(0.25), 6)
	heaped(kit, r * 0.72, 0.010 + levels * one * 0.85, one, 14, color, "gloss")
	kit.turned("glass", Transform3D.IDENTITY, [[0.0, 0.003], [r * 0.94, 0.0], [r, 0.010], [r, tall * 0.86], [r * 0.90, tall * 0.94], [r * 0.80, tall * 0.96], [r * 0.80, tall]], 22)
	kit.turned("metal", Craft.place(0, tall - 0.012, 0), [[r * 0.84, 0.0], [r * 0.86, 0.022], [r * 0.78, 0.032], [r * 0.2, 0.036], [r * 0.16, 0.052], [0.0, 0.056]], 20, Color(0.30, 0.26, 0.20))


## Red chillies tied along a string, hanging down from the origin.
static func chillies(kit: Craft, long: float) -> void:
	kit.rod("rope", Vector3.ZERO, Vector3(0, -long, 0), 0.0035, Color(0.8, 0.72, 0.6), 4)
	var count := int(long / 0.0125)
	for i in count:
		var turn := i * 2.399
		var y := -0.07 - (long - 0.07) * i / count
		var out := kit.rng.randf_range(0.040, 0.058)
		var from := Vector3(cos(turn) * 0.006, y, sin(turn) * 0.006)
		var to := from + Vector3(cos(turn) * out, -kit.rng.randf_range(0.035, 0.065), sin(turn) * out)
		kit.pole("gloss", [from, from.lerp(to, 0.35) + Vector3(0, 0.007, 0), to], [0.0042, 0.0072, 0.0014], 5, CHILLI * kit.vary(0.45))


## A plait of garlic.
static func garlic(kit: Craft, long: float) -> void:
	kit.wire("reed", [Vector3.ZERO, Vector3(0.008, -long * 0.5, 0), Vector3(0, -long, 0)], 0.010, Color(0.95, 0.88, 0.72))
	for i in int(long / 0.026):
		var turn := i * 2.2
		kit.turned("matt", Transform3D(Basis(Vector3(cos(turn), 0, sin(turn)), 0.9), Vector3(cos(turn) * 0.028, -0.09 - i * 0.026, sin(turn) * 0.028)), [[0.0, -0.022], [0.016, -0.018], [0.024, 0.0], [0.016, 0.016], [0.005, 0.028], [0.0, 0.040]], 9, Color(0.62, 0.55, 0.46) * kit.vary(0.15))


## Iron weights for the scales, the largest below.
static func weights(kit: Craft) -> void:
	for w: Array in [[0.0, 0.0, 0.050, 0.040], [0.0, 0.040, 0.040, 0.034], [0.0, 0.074, 0.030, 0.028], [0.105, 0.0, 0.042, 0.034], [0.10, 0.034, 0.024, 0.024]]:
		var r: float = w[2]
		var tall: float = w[3]
		kit.turned("rust", Craft.place(w[0], w[1], 0.012 * w[2]), [[0.0, 0.0], [r * 0.92, 0.0], [r, 0.004], [r, tall - 0.006], [r * 0.9, tall], [0.0, tall]], 6, Color(0.40, 0.39, 0.38))


## The book in which the shop keeps what everybody owes, bound in red cloth, with a pencil on it.
static func ledger(kit: Craft) -> void:
	kit.box("matt", Vector3(0, 0.013, 0), Vector3(0.158, 0.020, 0.318), Color(0.58, 0.50, 0.36), Vector3.ZERO, 0.002)
	for y: float in [0.0015, 0.0245]:
		kit.box("cloth", Vector3(0, y, 0), Vector3(0.168, 0.003, 0.330), Color(0.30, 0.030, 0.022), Vector3.ZERO, 0.001)
	kit.box("cloth", Vector3(-0.083, 0.013, 0), Vector3(0.005, 0.026, 0.330), Color(0.24, 0.024, 0.018), Vector3.ZERO, 0.001)
	kit.wire("rope", [Vector3(0.0, 0.027, -0.165), Vector3(0.004, 0.029, 0.0), Vector3(0.0, 0.027, 0.165), Vector3(0.03, 0.004, 0.20)], 0.0022, Color(1, 0.95, 0.85), 4)
	kit.rod("matt", Vector3(0.03, 0.030, -0.06), Vector3(0.052, 0.030, 0.10), 0.0036, Color(0.40, 0.21, 0.05), 6)


## A square oilcan with its lid soldered on, painted once.
static func oil_tin(kit: Craft, paint: Color) -> void:
	kit.box("metal", Vector3(0, 0.165, 0), Vector3(0.225, 0.33, 0.225), Color(0.36, 0.34, 0.30), Vector3.ZERO, 0.010)
	kit.box("gloss", Vector3(0, 0.165, 0), Vector3(0.228, 0.20, 0.228), paint, Vector3.ZERO, 0.010)
	kit.ring("metal", Vector3(0, 0.333, 0), Vector3.UP, 0.030, 0.006, Color(0.36, 0.34, 0.30), 12)
	kit.wire("metal", [Vector3(-0.08, 0.332, 0.06), Vector3(-0.05, 0.352, 0.06), Vector3(0.05, 0.352, 0.06), Vector3(0.08, 0.332, 0.06)], 0.004, Color(0.36, 0.34, 0.30))


# ---------------------------------------------------------------- cloth

## Cloth folded and stacked, one colour on the other.
static func folded(kit: Craft, colors: Array, size := Vector2(0.40, 0.30)) -> void:
	var y := 0.0
	for color: Color in colors:
		var tall := kit.rng.randf_range(0.035, 0.060)
		for k in 2:
			kit.soft_box("cloth", Craft.place(kit.rng.randf_range(-0.012, 0.012), y + tall * (0.25 + 0.5 * k), kit.rng.randf_range(-0.008, 0.008), Vector3(0, kit.rng.randf_range(-2.5, 2.5), 0)), Vector3(size.x, tall * 0.54, size.y), {"edge": tall * 0.24, "cell": 0.12, "color": color * kit.vary(0.12)})
		y += tall


## A shawl or shirt hung by one point from a peg at the origin, falling against a wall behind it (-z).
static func on_peg(kit: Craft, color: Color, wide: float, drop: float, kind := "cloth") -> void:
	kit.pole("timber", [Vector3(0, 0, -0.03), Vector3(0, 0.022, 0.065)], [0.013, 0.010], 8, DARK_WOOD)
	var phase := kit.rng.randf() * TAU
	var rows := []
	for j in 20:
		var v := j / 19.0
		var row := []
		for i in 37:
			var u := i / 36.0 - 0.5
			# Bunched at the peg, then falling almost straight, the edges a little shorter than the middle.
			var open := lerpf(0.12, 0.62, smoothstep(0.0, 0.45, v)) + 0.10 * v
			var fold := sin(u * 40.0 + phase + v * 1.2) * 0.022 + sin(u * 17.0 - phase) * 0.014
			var length := drop * (1.0 - 0.55 * u * u + 0.025 * sin(u * 9.0 + phase))
			var slope := absf(u) * 0.16 * (1.0 - smoothstep(0.0, 0.35, v))
			row.append(Vector3(u * wide * open + 0.018 * sin(v * 4.0 + phase), 0.015 - v * length - slope, 0.050 + fold * (0.35 + 0.8 * v)))
		rows.append(row)
	if kind == "folded_end":
		_folded_end(kit, rows, color, wide, drop)
	else:
		kit.sheet(kind, rows, color, 0.003)


## Keep the stitch count across the folds, even where they close up
## around the peg. The design used under the cups appears again in blue.
static func _folded_end(kit: Craft, rows: Array, color: Color, wide: float, drop: float) -> void:
	var bag := kit._bag("folded_end")
	var start := bag.uvs.size()
	kit.sheet("folded_end", rows, color)
	var hem: Array = rows.back()
	var columns := hem.size()
	for j in rows.size():
		var along := 1.618 - drop * (1.0 - float(j) / (rows.size() - 1))
		for i in columns:
			var across := 0.6185 + wide * (float(i) / (columns - 1) - 0.5)
			var point: Vector3 = rows[j][i]
			var index := start + j * columns + i
			bag.uvs[index] = Vector2(across, along)
			# Very little light finds its way into the valley next to the wall.
			bag.colors[index].a = smoothstep(0.025, 0.077, point.z)
	# Knotted tufts along the hem. Leave one pair of ends uncut.
	var before := kit.rng.state
	for i in range(0, columns, 3):
		var root: Vector3 = hem[i]
		var knot := root + Vector3(0.003 * sin(i), -0.013, 0.0)
		var tip := knot + Vector3(0.004 * sin(i * 2.8), -0.043 - 0.009 * cos(i * 5.3), 0.005)
		kit.pole("yarn", [root, knot, knot + Vector3.DOWN * 0.008, tip], [0.0028, 0.005, 0.0028, 0.009], 5, TURMERIC if i % 6 else MADDER)
		if i == 3:
			kit.rod("yarn", knot, tip + Vector3(-0.007, -0.034, 0.0), 0.0018, UNDYED)
			kit.rod("yarn", knot, tip + Vector3(-0.013, -0.029, 0.0), 0.0016, UNDYED)
	kit.rng.state = before


## A flat-woven rug `size` large, striped across.
static func rug(kit: Craft, size: Vector2, colors: Array) -> void:
	var x := -size.x * 0.5
	var i := 0
	while x < size.x * 0.5 - 0.001:
		var wide := minf([0.17, 0.045, 0.09, 0.03][i % 4], size.x * 0.5 - x)
		var rows := []
		for j in 13:
			var z := (j / 12.0 - 0.5) * size.y
			var lift := 0.012 + 0.004 * sin(z * 7.0 + x * 3.0)
			rows.append([Vector3(x, lift, z), Vector3(x + wide, lift + 0.0005, z)])
		kit.sheet("cloth", rows, colors[i % colors.size()])
		x += wide
		i += 1
	for s: float in [-1.0, 1.0]:
		for k in 44:
			var z := (k / 43.0 - 0.5) * size.y
			kit.rod("rope", Vector3(s * size.x * 0.5, 0.012, z), Vector3(s * (size.x * 0.5 + 0.055), 0.006, z + kit.rng.randf_range(-0.012, 0.012)), 0.0026, Color(1.1, 1.0, 0.85), 3)


# ---------------------------------------------------------------- toys

## A bullock of baked clay, as long as a hand.
static func clay_bullock(kit: Craft) -> void:
	kit.pole("clay", [Vector3(-0.072, 0.066, 0), Vector3(-0.055, 0.072, 0), Vector3(0.0, 0.066, 0), Vector3(0.035, 0.078, 0), Vector3(0.062, 0.088, 0)], [0.012, 0.027, 0.027, 0.029, 0.018], 10)
	kit.pole("clay", [Vector3(0.050, 0.085, 0), Vector3(0.078, 0.100, 0), Vector3(0.105, 0.086, 0)], [0.018, 0.018, 0.010], 9)
	for x: float in [-0.052, 0.038]:
		for z: float in [-0.017, 0.017]:
			kit.pole("clay", [Vector3(x, 0.062, z), Vector3(x, 0.0, z * 1.2)], [0.013, 0.010], 7)
	for z: float in [-1.0, 1.0]:
		kit.pole("clay", [Vector3(0.078, 0.110, z * 0.008), Vector3(0.078, 0.128, z * 0.026), Vector3(0.086, 0.146, z * 0.022)], [0.006, 0.005, 0.002], 6)
	for x: float in [-0.03, 0.0, 0.02]:
		kit.ring("matt", Vector3(x, 0.068, 0), Vector3.RIGHT, 0.0275, 0.0018, Color(0.62, 0.55, 0.42), 14, 4)


## A little cart to go with it.
static func toy_cart(kit: Craft) -> void:
	kit.box("timber", Vector3(0, 0.048, 0), Vector3(0.12, 0.010, 0.085))
	for z: float in [-0.055, 0.055]:
		kit.turned("clay", Craft.place(0, 0.036, z, Vector3(90, 0, 0)), [[0.0, -0.006], [0.034, -0.005], [0.036, 0.0], [0.034, 0.005], [0.0, 0.006]], 16)
	for z: float in [-0.03, 0.03]:
		kit.rod("timber", Vector3(0.05, 0.048, z), Vector3(0.17, 0.055, z * 0.4), 0.004)


## A rag doll, lying on its back along x.
static func doll(kit: Craft) -> void:
	kit.lump("cloth", Vector3(0.105, 0.026, 0), Vector3(0.056, 0.048, 0.052), Color(0.34, 0.19, 0.10), 12)
	kit.lump("yarn", Vector3(0.118, 0.026, 0), Vector3(0.052, 0.052, 0.062), Color(0.03, 0.02, 0.015), 10)
	kit.pole("cloth", [Vector3(0.08, 0.022, 0), Vector3(0.05, 0.024, 0), Vector3(0.0, 0.024, 0), Vector3(-0.07, 0.018, 0)], [0.014, 0.024, 0.030, 0.052], 11, Color(0.42, 0.05, 0.045))
	for s: float in [-1.0, 1.0]:
		kit.pole("cloth", [Vector3(0.055, 0.022, s * 0.02), Vector3(0.02, 0.014, s * 0.062)], [0.011, 0.009], 7, Color(0.34, 0.19, 0.10))
		kit.pole("cloth", [Vector3(-0.06, 0.014, s * 0.018), Vector3(-0.12, 0.012, s * 0.026)], [0.011, 0.009], 7, Color(0.34, 0.19, 0.10))


## A turned wooden top, upright on its point.
static func top(kit: Craft) -> void:
	kit.turned("gloss", Transform3D.IDENTITY, [[0.0, -0.036], [0.004, -0.028], [0.026, 0.0], [0.028, 0.010], [0.018, 0.020], [0.006, 0.024], [0.005, 0.034], [0.0, 0.035]], 16, Color(0.36, 0.09, 0.03))
	# A painted ring, by which one sees it turn.
	for i in 5:
		var turn := TAU * i / 5.0
		kit.box("painted", Vector3(cos(turn) * 0.0245, 0.0135, sin(turn) * 0.0245), Vector3(0.007, 0.0022, 0.007), Color(0.78, 0.62, 0.30), Vector3(0, -rad_to_deg(turn), 0), 0.0)


## The string that belongs to it.
static func top_string(kit: Craft) -> void:
	var path := []
	for i in 26:
		path.append(Vector3(0.05 + 0.012 * i * 0.35, 0.004, 0.0) + Vector3(cos(i * 0.7), 0, sin(i * 0.7)) * (0.035 - i * 0.0008))
	kit.wire("rope", path, 0.0016, Color(1.1, 1.0, 0.85), 4)


## A pair of worn leather shoes, side by side, their toes towards +x.
static func shoes(kit: Craft) -> void:
	for s: float in [-1.0, 1.0]:
		var leather := Color(0.17, 0.082, 0.040) * (1.0 if s > 0.0 else 0.92)
		var at := Vector3(0.012 * s, 0.006, 0.052 * s)
		var wide := func(u: float) -> float: return 0.030 + 0.012 * smoothstep(0.25, 0.68, u) - 0.036 * smoothstep(0.74, 1.0, u)
		var sole := [[], []]
		for i in 15:
			var u := i / 14.0
			for e in 2:
				sole[e].append(at + Vector3(u * 0.25 - 0.125, 0.012 * smoothstep(0.82, 1.0, u), (1.0 if e == 0 else -1.0) * (float(wide.call(u)) + 0.003)))
		kit.sheet("matt", sole, Color(0.30, 0.20, 0.12), 0.006)
		# The heel and the sides stand open, the toe is closed and turns up a little.
		for e: float in [-1.0, 1.0]:
			var low := []
			var high := []
			for i in 10:
				var u := i / 9.0 * 0.58
				var w: float = wide.call(u)
				low.append(at + Vector3(u * 0.25 - 0.125, 0.004, e * w))
				high.append(at + Vector3(u * 0.25 - 0.128, 0.050 - 0.012 * sin(u / 0.58 * PI), e * w * 0.86))
			kit.sheet("gloss", [low, high], leather, 0.003)
		var heel_low := []
		var heel_high := []
		for i in 7:
			var a := PI * (0.5 + i / 6.0)
			heel_low.append(at + Vector3(-0.125 + 0.014 * cos(a), 0.004, 0.030 * sin(a)))
			heel_high.append(at + Vector3(-0.128 + 0.012 * cos(a), 0.050, 0.026 * sin(a)))
		kit.sheet("gloss", [heel_low, heel_high], leather * 0.95, 0.003)
		var rows := []
		for i in 9:
			var u := 0.55 + 0.45 * i / 8.0
			var w: float = maxf(wide.call(u), 0.004)
			var tall := lerpf(0.044, 0.012, smoothstep(0.0, 1.0, (u - 0.55) / 0.45))
			var row := []
			for k in 9:
				var a := PI * k / 8.0
				row.append(at + Vector3(u * 0.25 - 0.125, 0.004 + 0.016 * smoothstep(0.80, 1.0, u) + tall * sin(a), w * cos(a)))
			rows.append(row)
		kit.sheet("gloss", rows, leather * 1.08, 0.003)


# ---------------------------------------------------------------- on the road

## A ring of stones with a small fire that has burnt down to its embers.
static func campfire(kit: Craft) -> void:
	for i in 9:
		var turn := TAU * i / 9.0 + kit.rng.randf_range(-0.1, 0.1)
		kit.lump("stone", Vector3(cos(turn) * 0.27, 0.035, sin(turn) * 0.27), Vector3(kit.rng.randf_range(0.12, 0.17), 0.11, 0.12), Color(0.34, 0.31, 0.28) * kit.vary(0.2), 9, 0.10)
	kit.lump("heap", Vector3(0, 0.015, 0), Vector3(0.46, 0.08, 0.46), Color(0.42, 0.41, 0.40), 14, 0.08)
	for i in 7:
		var turn := i * 2.399
		var way := Vector3(cos(turn), 0, sin(turn))
		kit.pole("matt", [way * 0.03 + Vector3(0, 0.075, 0), way * 0.19 + Vector3(0, 0.055, 0)], [0.012, 0.018], 6, Color(0.026, 0.023, 0.021))
		kit.pole("twig", [way * 0.19 + Vector3(0, 0.055, 0), way * 0.40 + Vector3(0, 0.050, 0)], [0.018, 0.017], 6, Color(0.62, 0.56, 0.50))
	for i in 16:
		var turn := i * 2.399
		var out := 0.022 * sqrt(float(i)) * 1.25
		kit.lump("embers", Vector3(cos(turn) * out, 0.055 + 0.014 * (i % 2), sin(turn) * out), Vector3(0.040, 0.026, 0.034), Color.WHITE * kit.rng.randf_range(0.35, 1.1), 6, 0.2)


## Cut straw thrown down for the animals.
static func fodder(kit: Craft, r: float, tall: float) -> void:
	kit.lump("heap", Vector3(0, tall * 0.05, 0), Vector3(r * 1.7, tall * 1.5, r * 1.5), Color(0.40, 0.27, 0.115), 16, 0.16)
	for i in 620:
		var turn := kit.rng.randf() * TAU
		var out := sqrt(kit.rng.randf()) * 1.22
		var bump := 1.0 + 0.22 * sin(turn * 3.0 + r * 9.0)
		var at := Vector3(cos(turn) * out * r * bump, maxf(tall * 0.86 * (1.0 - out * out * 0.78) + kit.rng.randf_range(-0.01, 0.03), 0.012), sin(turn) * out * r * 0.9 * bump)
		var way := Vector3(kit.rng.randfn(), kit.rng.randfn() * 0.34, kit.rng.randfn()).normalized() * kit.rng.randf_range(0.05, 0.15)
		var tone := kit.rng.randf_range(0.42, 0.95)
		kit.wire("reed", [at - way, at + Vector3(0, 0.012, 0), at + way - Vector3(0, 0.014, 0)], 0.0028, Color(0.92, 0.74, 0.42) * tone, 3)


## A water trough made of half a hollowed trunk.
static func trough(kit: Craft) -> void:
	for s: float in [-1.0, 1.0]:
		kit.box("timber", Vector3(0, 0.17, s * 0.185), Vector3(1.05, 0.26, 0.035), DARK_WOOD, Vector3(s * 9, 0, 0), 0.008)
		kit.box("timber", Vector3(s * 0.50, 0.15, 0), Vector3(0.035, 0.24, 0.36), DARK_WOOD, Vector3.ZERO, 0.008)
	kit.box("timber", Vector3(0, 0.055, 0), Vector3(1.02, 0.03, 0.34), DARK_WOOD)
	kit.box("gloss", Vector3(0, 0.21, 0), Vector3(0.98, 0.004, 0.36), Color(0.045, 0.044, 0.036))


## A round cage of cane to keep hens under.
static func coop(kit: Craft) -> void:
	for i in 20:
		var turn := TAU * i / 20.0
		var way := Vector3(cos(turn), 0, sin(turn))
		kit.wire("reed", [way * 0.33, way * 0.345 + Vector3(0, 0.16, 0), way * 0.28 + Vector3(0, 0.34, 0), way * 0.13 + Vector3(0, 0.44, 0), way * 0.075 + Vector3(0, 0.45, 0)], 0.0062, kit.vary(0.2, Color(0.90, 0.80, 0.62)), 5)
	for ring: Array in [[0.02, 0.333], [0.10, 0.342], [0.18, 0.343], [0.26, 0.318], [0.34, 0.282], [0.41, 0.195], [0.45, 0.080]]:
		kit.ring("reed", Vector3(0, ring[0], 0), Vector3.UP, ring[1], 0.0068, Color(0.84, 0.74, 0.56), 26, 5)
