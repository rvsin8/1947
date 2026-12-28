extends Node3D
## Kiran's right hand. Contact points follow the flare of a brass
## tumbler, with the fingers behind the rim and thumb towards the eyes.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Settings := preload("res://scripts/core/settings.gd")

# Linear reflectance, matched to the family in the same courtyard light.
const SKIN := Color(0.39, 0.155, 0.084)
const NAIL := Color(0.57, 0.28, 0.19)
const INDIGO := Color(0.027,0.108,0.155)
const ROSE := Color(0.51,0.074,0.049)
const YARN := Color(0.82,0.43,0.075)


const AXIS := Vector3(0.46,-0.59,0.82)
const WRIST := Vector3(0.089,0.014,0.064)
const DROP := 0.023
var water: Node3D
var cuff: Node3D
var covered := false
var _slide := 0.0
var _tilt := 0.0
var _swing := 0.0


func _init(wear_kara := true, short_cuff := false) -> void:
	name = "AnEmptyCup"
	var kit := Craft.new(25)
	kit.steady = true
	# Cross sections in millimetres from below the cuff to the knuckles.
	var folds: Array = []
	for section: Array in [[128,-45,141,27,25],[111,-21,105,24,21],[86,20,58,21,17],
			[75,30,44,20,16],[66,39,29,22,15],[60,42,20,26,16],[52,44,12,29,15],
			[47,45,3,31,13],[43,45,-7,31,11],[39,44,-14,29,9],[35,45,-19,26,5]]:
		if short_cuff and section[0]==128:
			continue
		var ring := []
		for i in 21:
			var a := TAU * i / 20.0
			var center := Vector3(section[0], section[1], section[2])
			var thick: float = section[4] * cos(a)
			ring.append((center + Vector3(thick,section[3] * sin(a),-thick * 0.35)) * 0.001)
		folds.append(ring)
	kit.sheet("palm", folds, SKIN)
	for j in 4:
		_digit(kit,j)
	# The thumb crosses the near wall to steady the cup.
	kit.pole("palm",[Vector3(0.061,0.050,0.021),Vector3(0.053,0.058,0.033),Vector3(0.038,0.065,0.041),
		Vector3(0.025,0.065,0.043),Vector3(0.019,0.067,0.044),Vector3(0.009,0.071,0.043),
		Vector3(0.003,0.073,0.042),Vector3(0.000,0.074,0.041),Vector3(-0.001,0.074,0.040)],
		[0.010,0.0143,0.0105,0.009,0.0097,0.0091,0.0082,0.006,0.003],20,SKIN)
	kit.set_at(Craft.place(0.008,0.0718,0.051,Vector3(-14,-5,-18)),
		func() -> void: kit.lump("palm",Vector3.ZERO,Vector3(0.012,0.0102,0.0024),NAIL,16))
	kit.wire("palm",[Vector3(0.020,0.064,0.053),Vector3(0.022,0.067,0.053),Vector3(0.024,0.070,0.051)],0.00038,SKIN * 0.65)
	if wear_kara:
		# A plain kara, turned in steel. It never leaves the wrist.
		var axis := AXIS.normalized()
		var at := WRIST-axis*0.011
		kit.ring("metal",at,axis,0.024,0.00265,Color(0.47,0.48,0.47),48,12)
		kit.ring("metal",at-axis*0.0016,axis,0.0258,0.00042,Color(0.81,0.83,0.87),48,8)
	kit.hang(self,"Hand",0.0,false)
	_sleeve(short_cuff)
	visible = false


static func _digit(kit: Craft, i: int) -> void:
	var y := 0.067 - 0.015 * i
	var fat := 0.0081 - 0.00045 * i
	var reach: float = [2.55,2.76,2.67,2.31][i]
	var around := []
	var radii := []
	for a: float in [0.15,0.38,0.68,0.94,1.08,1.35,1.57,1.77,2.0,reach-0.19,reach-0.11,reach-0.045,reach]:
		var r := 0.028 + 0.084 * y + fat * 0.97 + 0.0028 * cos(a * 3.0) * cos(a * 3.0)
		around.append(Vector3(cos(a) * r, y + (0.001 - i * 0.0009) * a, -sin(a) * r))
		radii.append(fat * (0.96 + 0.075 * cos(a * 6.5)) * lerpf(0.27,1.0,smoothstep(0.0,0.21,reach - a)))
	kit.pole("palm",around,radii,16,SKIN)


func _sleeve(short_cuff: bool) -> void:
	var kit := Craft.new(238)
	kit.steady = true
	var axis := AXIS.normalized()
	var start := WRIST
	var path := []
	for length: float in [-0.002,0.0,0.002,0.012,0.038,0.043,0.050,0.062,0.085,0.155,0.20]:
		path.append(start + axis * length)
	var radii := [0.023,0.028,0.029,0.029,0.030,0.028,0.034,0.038,0.036,0.044,0.045]
	if short_cuff:
		path.resize(8)
		radii.resize(8)
	kit.pole("cloth",path,radii,32,INDIGO)
	for j in 3:
		kit.ring("cloth",start + axis * (0.006 + 0.006 * j),axis,0.0293,0.0017 if j == 1 else 0.00084, ROSE if j == 1 else YARN,32)
	cuff = kit.hang(self,"Sleeve",0.0,false)


func wear_low(low: bool, snap := false) -> void:
	covered = low
	if snap:
		_slide = 1.0 if low else 0.0
		cuff.position = -AXIS.normalized()*DROP*_slide


func _adjust(delta: float) -> void:
	var to := 1.0 if covered else 0.0
	if _slide==to:
		return
	_slide = move_toward(_slide,to,delta/0.44)
	cuff.position = -AXIS.normalized()*DROP*smoothstep(0.0,1.0,_slide)


func fill() -> void:
	var kit := Craft.new(149)
	kit.steady = true
	kit.turned("gloss",Transform3D.IDENTITY,[[0,0],[0.033,0],[0.033,0.002],[0.032,0.0008],[0.0,0.00075]],32,Color(0.082,0.185,0.176))
	kit.ring("gloss",Vector3(0,0.001,0),Vector3.UP,0.0319,0.00055,Color(0.59,0.64,0.51),32)
	water = kit.hang(self,"Water",0.0,false)
	water.position.y = 0.108


func carry(camera: Camera3D, speed: float, elapsed: float, giving: float, delta: float) -> void:
	present(camera,1.0,giving, false)
	if water == null:
		return
	_adjust(delta)
	# Looking down brings the child's wrist into view. The tumbler stays
	# upright in the room throughout the movement, even in a steep glance.
	var inspect := smoothstep(0.19,0.81,-camera.rotation.x)*(1.0-smoothstep(0.0,0.72,giving))
	var gaze := smoothstep(0.22,0.83,absf(camera.rotation.x))*(1.0-smoothstep(0.0,0.75,giving))
	if inspect>0.0:
		var near := Vector3(-0.052,-0.055,-0.335)
		near.y *= tan(deg_to_rad(camera.fov*0.5))/tan(deg_to_rad(31.0))
		global_position = global_position.lerp(camera.to_global(near),inspect)
	# A little inertia, with a spring back to level when the child stops.
	var step := 0.0 if Settings.steady_view else minf(1.0,speed / 2.4)
	var lift := 0.007 * sin(elapsed * 2.0) * step
	global_position += camera.global_basis.y * lift
	var target := clampf(-camera.rotation.x,-0.19,0.24) + sin(elapsed) * step * 0.028
	rotate_object_local(Vector3.RIGHT,target + 0.078)
	if gaze>0.0:
		var upright := Basis(Vector3.UP,camera.rotation.y-0.18)*Basis(Vector3.BACK,0.041)
		global_basis = global_basis.slerp(upright,gaze)
	var slope := -clampf(global_rotation.x,-0.136,0.136)
	_swing += (slope - _tilt) * minf(0.04,delta) * 210.0
	_swing *= exp(-6.0 * delta)
	_tilt = clampf(_tilt + _swing * minf(0.04,delta),-0.20,0.20)
	water.rotation = Vector3(_tilt,0.0,-0.041 + step * 0.038 * sin(elapsed))


## Show the hand in the child's own field of view. No forced camera motion.
func present(camera: Camera3D, lifted: float, giving: float, play_shop := true) -> void:
	visible = lifted > 0.01
	if not visible:
		return
	var anchor := Vector3(0.153, -0.174, -0.352)
	var scale_fov := tan(deg_to_rad(camera.fov * 0.5)) / tan(deg_to_rad(31.0))
	anchor.y *= scale_fov
	var ratio := camera.get_viewport().get_visible_rect().size.aspect()
	anchor.x *= minf(1.0,ratio * 0.84)
	var reach := smoothstep(0.0,0.74,giving)
	var lower := 1.0 - smoothstep(0.0,1.0,lifted) + smoothstep(0.48,1.0,giving)
	anchor += Vector3(-0.043 * reach, 0.009 * reach - lower * 0.25 * scale_fov, -0.105 * reach)
	# In the make-believe shop, turn the opening towards the customer.
	# Hold the offered cup in view before the wrist drops away at release.
	if play_shop:
		var offer := reach * (1.0 - smoothstep(0.72, 1.0, giving))
		anchor += Vector3(-0.080, 0.044 * scale_fov, -0.018) * offer
	var tip := 0.0 if Settings.steady_view else sin(giving * PI) * 0.16
	var pose := Basis.from_euler(Vector3(0.082 + tip, -0.39, 0.055 - tip * 0.6))
	global_transform = camera.global_transform * Transform3D(pose, anchor)


static func sleeve(parent: Node,upper: bool) -> Node3D:
	var k := Craft.new(527)
	k.steady = true
	var line := []
	for t: float in [-.083,-.052,0.,.22,.47,.49,.53,.8,.97,1.02,1.07]:
		line.append(Vector3.UP*t)
	var radii := [.029,.041,.047,.048,.045,.052,.049,.052,.053,.041,.023] if upper else [.019,.032,.039,.041,.039,.041,.043,.041,.047,.04,.03]
	k.pole("cloth",line,radii,18,INDIGO)
	return k.hang(parent,"Indigo",.0,false)


static func _join(part: Node3D, a: Vector3, b: Vector3) -> void:
	var axis := b-a
	var wide := axis.cross(Vector3.RIGHT).normalized()
	if wide.length_squared()<.5:
		wide = Vector3.FORWARD
	part.global_transform = Transform3D(Basis(wide,axis,wide.cross(axis).normalized()),a)


## The hinge bends out and down. The forearm goes a little way inside
## the embroidered cuff, covering its cut even at full reach.
func fit_arm(upper: Node3D, lower: Node3D, shoulder: Vector3, outward: Vector3) -> void:
	var cuff := to_global(WRIST+AXIS.normalized()*.048)
	var line := cuff-shoulder
	var pole := outward.slide(line.normalized()).normalized()
	var elbow := shoulder.lerp(cuff,.52)+pole*sqrt(maxf(.001,.247*.247-line.length_squared()*.25))
	_join(lower,cuff,elbow)
	_join(upper,elbow,shoulder)
