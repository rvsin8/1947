extends Node3D
## October. Kiran uses her left hand for the glass and her right to tilt
## a small brass kettle. The lip is the pivot, so the liquid hits the
## inside of the glass at every angle. The camera stays with the child.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const Settings := preload("res://scripts/core/settings.gd")
const LIP := Vector3(-0.148, 0.126, 0.0)
const GRIP := Vector3(0.103, 0.076, 0.0)
const REST := Vector3(0.605, 0.003, -0.065)
const SAUCER := Vector3(-0.54, 0.013, -0.05)
const OFFERED := Vector3(-0.326, 0.003, -0.298)
const FIRST_DROP := 1.22
const LOWER := 2.53
const DURATION := 3.88
const WARM := Color(1.06, 0.81, 0.65)
const CHAI := Color(0.36, 0.134, 0.035)
const EBO := Color(0.067, 0.026, 0.013)

var kettle: Node3D
var glass: Node3D
var _warmth: ShaderMaterial
var _rise := 0.0
var surface: Node3D
var left: Offer
var right: Node3D
var stream: Node3D
var held := false
var _near: Node3D
var _far: Node3D
var _pose := Transform3D.IDENTITY
var _hands := Transform3D.IDENTITY


func build(cup: Node3D) -> void:
	name = "TheFirstCup"
	glass = cup
	glass.reparent(self, false)
	glass.position = SAUCER
	glass.visible = true
	kettle = _kettle()
	kettle.position = REST
	kettle.rotation.y = 0.25


func _kettle() -> Node3D:
	var k := Craft.new(7001)
	k.steady = true
	k.turned("matt", Transform3D.IDENTITY,
			[[0.0,0.002],[0.055,0.0],[0.064,0.005],[0.073,0.017],[0.076,0.025]],36,Color(0.090,0.058,0.044))
	k.turned("brassware", Transform3D.IDENTITY,
			[[0.076,0.024],[0.078,0.034],[0.079,0.054],[0.076,0.074],[0.069,0.090],
			[0.057,0.105],[0.043,0.112],[0.043,0.119],[0.049,0.12],[0.049,0.124],[0,0.124]],48,WARM)
	k.turned("brassware", Craft.place(0,0.125,0),
			[[0.0,0.0],[0.050,0],[0.051,0.003],[0.047,0.005],[0.039,0.006],[0.034,0.009],
			[0.015,0.014],[0,0.014]],44)
	k.turned("matt", Craft.place(0,0.137,0),
			[[0.008,0],[0.007,0.005],[0.012,0.012],[0.012,0.014],[0.008,0.017],[0,0.018]],18,EBO)
	# Two overlaps where the smith has rolled the rim. Soot stops above the foot.
	for pair: Array in [[0.026,0.076],[0.030,0.077],[0.081,0.073],[0.114,0.043]]:
		k.ring("brassware", Vector3.UP*pair[0], Vector3.UP, pair[1], 0.0013, Color(1.30,1.20,1.18),44)
	for i in 31:
		var out := Vector3(cos(i*TAU/31.0),0,sin(i*TAU/31.0))
		k.lump("brassware",out*0.079+Vector3.UP*0.051,Vector3(0.003,0.003,0.003),Color(0.60,0.59,0.54),5)
	# A rolled spout whose opening remains dark when the pot is tipped.
	var neck := [Vector3(-0.048,0.054,0),Vector3(-0.082,0.057,0),Vector3(-0.098,0.073,0),
			Vector3(-0.111,0.096,0),Vector3(-0.124,0.115,0),Vector3(-0.139,0.124,0),LIP]
	k.pole("brassware", neck, [0.024,0.022,0.016,0.013,0.009,0.007,0.0082], 24,WARM)
	var normal := Vector3(-1,0.26,0).normalized()
	k.ring("brassware",LIP,normal,0.0076,0.0014,Color(1.39,1.39,1.19))
	k.rod("matt",LIP,LIP+normal*0.0007,0.0066,Color(0.052,0.032,0.015),16)
	k.wire("brassware",[Vector3(0.047,0.105,0),Vector3(0.091,0.114,0),
			GRIP+Vector3.UP*0.029,GRIP-Vector3.UP*0.032,Vector3(0.094,0.034,0),Vector3(0.069,0.046,0)],0.0048)
	k.rod("matt",GRIP-Vector3.UP*0.034,GRIP+Vector3.UP*0.033,0.010,EBO,16)
	for sign_y: int in [-1,1]:
		k.ring("brassware",GRIP+Vector3.UP*0.031*sign_y,Vector3.UP,0.0095,0.0016)
	return k.hang(self,"Kettle")


## Contact follows the nearly vertical wooden grip, including when it
## tips. The palm lies beyond it and the fingers curl back round.
func _hand() -> Node3D:
	var k := Craft.new(678)
	k.steady = true
	k.lump("palm",Vector3(0.022,-0.003,0.002),Vector3(0.035,0.062,0.034),Offer.SKIN,20)
	for i in 4:
		var y := 0.019-i*0.013
		var pad := 0.0074-i*0.0004
		k.pole("palm",[Vector3(0.018,y,0),Vector3(0.012,y,-0.012),Vector3(0.003,y,-0.016),
				Vector3(-0.009,y,-0.013),Vector3(-0.015,y,-0.005),Vector3(-0.014,y,0.003),Vector3(-0.011,y,0.011)],
			[pad*1.32,pad*1.10,pad*1.06,pad,pad,pad*0.96,pad*0.62],14,Offer.SKIN)
		k.lump("palm",Vector3(-0.012,y,0.010),Vector3(0.0068,0.0039,0.0028),Offer.NAIL,12)
	k.pole("palm",[Vector3(0.028,0.004,0.008),Vector3(0.019,0.009,0.019),
			Vector3(0.005,0.017,0.020),Vector3(-0.010,0.019,0.020),Vector3(-0.015,0.02,0.018)],
			[0.016,0.014,0.011,0.009,0.005],18,Offer.SKIN)
	k.lump("palm",Vector3(-0.011,0.019,0.028),Vector3(0.007,0.005,0.002),Offer.NAIL,16)
	var axis := Vector3(0.77,-0.30,0.54).normalized()
	var wrist := Vector3(0.061,-0.017,0.027)
	k.pole("palm",[Vector3(0.025,-0.003,0.002),wrist-axis*0.006,wrist+axis*0.012],
			[0.024,0.019,0.021],20,Offer.SKIN)
	k.pole("cloth",[wrist,wrist+axis*0.018,wrist+axis*0.056,wrist+axis*0.14,wrist+axis*0.17],
			[0.027,0.029,0.038,0.043,0.044],24,Offer.INDIGO)
	k.ring("metal",wrist-axis*0.009,axis,0.0235,0.0023,Color(0.31,0.32,0.30),38)
	for i in 4:
		k.ring("cloth",wrist+axis*(0.004+0.005*i),axis,0.0275+0.0006*i,0.0015,Offer.ROSE if i%2==0 else Offer.YARN)
	var hand := k.hang(kettle,"RightHand",0.0,false)
	hand.position = GRIP
	return hand


## Beyond the cuff the fabric folds back towards the shoulder. In
## particular a wide lens can see the full reach to the edge of the tray.
func _sleeve(side: String) -> Node3D:
	var k := Craft.new(16)
	k.steady = true
	k.lump("cloth",Vector3.ZERO,Vector3.ONE*0.091,Offer.INDIGO,18)
	k.pole("cloth",[Vector3.ZERO,Vector3.BACK*0.06,Vector3(0,-0.011,0.11),
			Vector3(0,-0.018,0.17),Vector3(0,-0.021,0.19),Vector3(0,-0.022,0.21),
			Vector3(0,-0.019,0.23),Vector3(0,-0.010,0.31),Vector3.BACK*0.40],
			[0.043,0.047,0.048,0.051,0.056,0.050,0.055,0.055,0.063],20,Offer.INDIGO)
	return k.hang(self,side,0.0,false)


func _link(sleeve: Node3D, joint: Vector3, side: float) -> void:
	var elbow := Vector3(0.465,0.206,0.092) if side>0 else Vector3(-0.204,0.21,0.29)
	var to := _hands*elbow-joint
	var attach := Basis.looking_at(to,Vector3.UP,true)
	attach.z *= to.length()/0.40
	sleeve.global_transform = Transform3D(attach,joint)


## Fix the pose in the world once. Looking away doesn't move the stream
## sideways or turn a level cup into a sloping one.
func take(camera: Camera3D) -> void:
	held = true
	var yaw := Basis(Vector3.UP,camera.global_rotation.y)
	var reach := clampf(0.276/tan(deg_to_rad(camera.fov*0.5)),0.34,0.535)
	var pose := camera.global_position+yaw*Vector3(-0.075,-0.208,-reach)
	pose.y = maxf(pose.y-0.035,global_position.y+0.049)
	_pose = Transform3D(yaw,pose)
	_hands = Transform3D(yaw,camera.global_position+yaw*Vector3(0,-0.50,-reach*0.61))
	# The grip is mirrored, but a second steel bangle is not worn.
	left = Offer.new(false)
	left.name = "LeftHand"
	add_child(left)
	left.visible = true
	right = _hand()
	_near = _sleeve("NearSleeve")
	_far = _sleeve("FarSleeve")
	var tea := Craft.new(991)
	tea.steady = true
	tea.turned("gloss",Transform3D.IDENTITY,[[0,0],[0.033,0],[0.033,0.0018],[0.029,0.002],[0,0.0014]],28,CHAI)
	tea.ring("gloss",Vector3.ZERO,Vector3.UP,0.0319,0.0008,Color(0.76,0.44,0.18))
	for i in 18:
		var at := Vector3(0.029,0.0015,0).rotated(Vector3.UP,i*0.085+1.3)
		tea.lump("gloss",at,Vector3.ONE*tea.rng.randf_range(0.0006,0.002),Color(0.69,0.43,0.21),6)
	surface = tea.hang(glass,"MilkTea",0,false)
	surface.visible = false
	var stream_kit := Craft.new(848)
	stream_kit.steady = true
	var trail := []
	var width := []
	for i in 23:
		var u := i/22.0
		trail.append(Vector3(-0.022*u,-u*u,0))
		width.append(0.006/sqrt(1.0+u*3.8))
	# A unit of fall is 15 cm. The meniscus shortens the fall as it rises.
	for i in trail.size():
		trail[i].y *= 0.15
	stream_kit.pole("gloss",trail,width,12,Color(0.52,0.21,0.087))
	stream = stream_kit.hang(self,"TeaStream",0.0,false)
	stream.visible = false
	_shadows(false)


func _shadows(on: bool) -> void:
	for item: Node3D in [glass,kettle]:
		for part: Node in item.get_children():
			if part is MeshInstance3D:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_pour(seconds: float) -> void:
	var up := smoothstep(0.22,0.99,seconds)
	var home := smoothstep(2.92,3.67,seconds)
	var turn := smoothstep(0.81,1.30,seconds)*(1.0-smoothstep(2.36,2.93,seconds))
	var raised := smoothstep(1.01,1.89,seconds)*(1.0-smoothstep(1.89,2.68,seconds))
	var strength := smoothstep(FIRST_DROP,FIRST_DROP+0.09,seconds)*(1.0-smoothstep(2.30,LOWER,seconds))
	var fill := smoothstep(FIRST_DROP+0.07,LOWER,seconds)
	var idle := 0.0 if Settings.steady_view else sin(seconds*3.6)*0.002
	var space := _pose
	space.origin.y += idle
	var grasp := smoothstep(0,0.22,seconds)*(1.0-smoothstep(3.67,DURATION,seconds))
	var travel := up-home
	var base := global_transform*(SAUCER if home<=0.0 else OFFERED)
	glass.global_position = base.lerp(space.origin,travel)+Vector3.UP*0.081*sin(PI*travel)
	left.global_basis = (space.basis*Basis(Vector3.UP,-0.30)).scaled_local(Vector3(-1,1,1))
	left.global_position = (_hands*Vector3(-0.15,0,0)).lerp(glass.global_position,grasp)
	var mouth := Vector3(0.022+(1.0-turn)*0.080,0.196+raised*0.046,-0.003)
	var tilt := Basis(Vector3.BACK,0.16+0.74*turn)
	var lift := smoothstep(0.22,1.05,seconds)*(1.0-smoothstep(2.92,3.67,seconds))
	var rest_pose := global_transform*Transform3D(Basis(Vector3.UP,0.25),REST)
	kettle.global_transform = rest_pose.interpolate_with(space*Transform3D(tilt,mouth-tilt*LIP),lift)
	kettle.global_position.y += 0.062*sin(lift*PI)
	right.rotation.z = -0.17*turn
	right.global_position = (_hands*Vector3(0.15,0,0)).lerp(kettle.global_transform*GRIP,grasp)
	var elbow := Vector3(0.089,0.014,0.064)+Vector3(0.46,-0.59,0.82).normalized()*0.194
	_link(_near,left.global_transform*elbow,-1.0)
	elbow = Vector3(0.061,-0.017,0.027)+Vector3(0.77,-0.30,0.54).normalized()*0.163
	_link(_far,right.global_transform*elbow,1.0)
	stream.visible = strength>0.001
	if stream.visible:
		var fall := maxf(0.012,mouth.y-0.023-fill*0.082)
		var extent := smoothstep(FIRST_DROP,FIRST_DROP+0.11,seconds)
		var thin := maxf(0.06,strength)*(0.95+0.05*cos(seconds*61.0))
		var thick := Vector3(thin,fall/0.15*extent,thin)
		# Thinning must not move the point of contact with the milk.
		var arc := Basis.from_scale(thick)
		arc.y.x = (mouth.x-0.022*thin)/0.15*extent
		stream.global_transform = space*Transform3D(arc,mouth)
	surface.visible = fill>0.00001
	surface.position.y = 0.024+0.081*fill
	surface.scale = Vector3(0.79+0.21*fill,1,0.79+0.21*fill)


func set_down() -> void:
	held = false
	stream.queue_free()
	glass.transform = Transform3D(Basis.IDENTITY,OFFERED)
	kettle.transform = Transform3D(Basis(Vector3.UP,0.21),REST)
	left.queue_free()
	right.queue_free()
	_near.queue_free()
	_far.queue_free()
	_shadows(true)
	# In July the cups were empty. Let the first real cup give off heat
	# over the green of her kurta as she takes it in her hands.
	var breath := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.148, 0.192)
	breath.mesh = sheet
	breath.name = "FirstCup"
	breath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	breath.position = Vector3(0, 0.202, 0)
	_warmth = ShaderMaterial.new()
	_warmth.shader = preload("res://shaders/milk_tea.gdshader")
	_warmth.set_shader_parameter("grain", preload("res://assets/textures/materials/noise.png"))
	breath.material_override = _warmth
	glass.add_child(breath)


func _process(delta: float) -> void:
	if _warmth and not Settings.steady_view and is_visible_in_tree():
		_rise += delta
		_warmth.set_shader_parameter("rise", _rise)
