extends Node3D
## What the third door looks like to the people who live behind it.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Settings := preload("res://scripts/core/settings.gd")
const HARDWARE := Color(0.135,0.109,0.074)
const GOLD := Color(1.14,0.95,0.76)
const RING := Vector3(1.19,1.275,-0.156)
var handle: Node3D
var bolt: Node3D
var night: Array[Node3D] = []
var light: OmniLight3D
var spark: OmniLight3D


func build(leaf: Node3D) -> void:
	name = "InnerFace"
	leaf.add_child(self)
	var k := Craft.new(4509)
	for i in 10:
		var x := 0.146+0.15*i
		k.box("timber",Vector3(x,1.115,-0.087),Vector3(0.147,2.07,0.018),
				Color(0.687,0.956,1.19)*k.rng.randf_range(0.73,1.04),Vector3.ZERO,0.002)
	for y: float in [0.221,0.885,1.528,2.045]:
		k.box("painted",Vector3(0.818,y,-0.109),Vector3(1.518,0.106,0.039),Fronts.TEAL)
		k.box("painted",Vector3(0.818,y+0.046,-0.129),Vector3(1.519,0.013,0.006),Fronts.OCHRE)
		for i in 10:
			k.lump("metal",Vector3(0.149+i*0.15,y,-0.132),Vector3(0.021,0.02,0.014),HARDWARE,7)
	k.box("painted",Vector3(0.819,1.12,-0.137),Vector3(0.052,2.067,0.021),Fronts.TEAL)
	# A broad iron tongue with two staples. It slides left clear of the jamb.
	for x: float in [1.139,1.491]:
		k.box("metal",Vector3(x,1.534,-0.158),Vector3(0.083,0.164,0.086),HARDWARE,Vector3.ZERO,0.005)
		for y: float in [1.465,1.597]:
			k.lump("brassware",Vector3(x,y,-0.201),Vector3(0.021,0.022,0.013),GOLD,8)
	var tongue := Craft.new(826)
	tongue.rod("metal",Vector3(0.778,1.531,-0.168),Vector3(1.686,1.531,-0.168),0.028,Color(0.30,0.231,0.171),12)
	tongue.rod("metal",Vector3(1.095,1.531,-0.168),Vector3(1.095,1.46,-0.257),0.02,HARDWARE,12)
	tongue.lump("brassware",Vector3(1.095,1.46,-0.257),Vector3.ONE*0.046,GOLD,18)
	bolt = tongue.hang(self,"Tongue",0.0,false)
	# A ring that strikes the metal flower and swings back.
	k.set_at(Craft.place(1.19,1.195,-0.112,Vector3(0,180,0)),func() -> void:
		Fronts._rosette(k,Vector3.ZERO,0.103,Fronts.OCHRE))
	k.ring("brassware",Vector3(1.19,1.195,-0.123),Vector3.FORWARD,0.111,0.006,GOLD)
	k.rod("rust",RING+Vector3(-0.034,0,0),RING+Vector3(0.034,0,0),0.018)
	k.hang(self,"ScrubbedBoards",0.0,false)
	var pull := Craft.new(260)
	pull.ring("brassware",Vector3(0,-0.062,0),Vector3.FORWARD,0.061,0.011,GOLD,36,10)
	pull.lump("brassware",Vector3(0,-0.124,0),Vector3(0.037,0.031,0.033),GOLD,16)
	handle = pull.hang(self,"Handle",0.0,false)
	handle.position = RING


func by_lamplight(yard: Node3D,lane: Node) -> void:
	var bracket := Craft.new(4810)
	# In the passage itself a peg and a pair of bare hooks.
	for x: float in [4.688,7.412,7.681]:
		bracket.rod("timber",Vector3(x,1.81,-22.668),Vector3(x,1.81,-23.065),0.026)
		bracket.rod("timber",Vector3(x,1.61,-22.668),Vector3(x,1.807,-22.971),0.025)
		bracket.rod("rust",Vector3(x,1.81,-23.062),Vector3(x,1.867,-23.062),0.006)
	bracket.box("beam",Vector3(6,3.255,-27.894),Vector3(8.44,0.173,0.135))
	bracket.wire("rope",[Vector3(6.08,3.29,-27.996),Vector3(6.08,3.357,-27.96),Vector3(6.11,3.35,-27.807),
			Vector3(6.134,3.13,-27.828),Vector3(6.135,2.52,-27.838)],0.009)
	bracket.ring("metal",Vector3(6.14,2.512,-27.838),Vector3.RIGHT,0.022,0.006,HARDWARE)
	night.append(bracket.hang(yard,"Hooks"))
	var lantern: Node3D = yard._put("lantern",Vector3(4.688,1.839,-23.02),26.0,{"lit":true})
	night.append(lantern)
	light = lane.glow(lantern,1.63,6.4,-0.219)
	light.light_color = Color(1.0,0.713,0.453)
	light.visible = true
	var little: Node3D = yard._put("lantern",Vector3(6.14,2.505,-27.84),-19.0,{"lit":true})
	night.append(little)
	spark = lane.glow(little,2.42,6.6,-0.216)
	spark.light_color = Color(1.0,0.751,0.556)
	spark.visible = true


func swing(elapsed: float, tap_time: float, opening: float, unlocked := false) -> void:
	var age := elapsed-tap_time
	var pull := 0.0
	if age>=0.0 and age<1.0:
		pull = maxf(0.0,sin(age*21.0))*exp(-4.0*age)
	handle.rotation.x = 0.085+pull*0.84
	bolt.position.x = -0.182*(1.0 if unlocked else smoothstep(-0.74,-0.05,opening))
	if is_instance_valid(light) and not Settings.steady_view:
		light.light_energy = 1.63+0.052*sin(elapsed*8.96)*sin(elapsed*3.46)
		spark.light_energy = 2.42+0.075*cos(elapsed*9.23)*sin(elapsed*1.58)


func clear_lights() -> void:
	for prop in night:
		prop.queue_free()
	night.clear()
	light = null
	spark = null


## Brick returns, a timber lintel and clothes hanging where they were dried.
## The narrow high window borrows light from over the gate.
static func inside(k: Craft) -> void:
	var wood := Fronts.TEAL
	k.set_at(Craft.place(6,0,-22.685,Vector3(0,180,0)),func() -> void:
		for s: float in [-1,1]:
			k.box("band",Vector3(2.487*s,0.196,0.026),Vector3(3.282,0.387,0.079),Color(0.555,0.487,0.495))
			k.box("painted",Vector3(2.487*s,0.425,0.053),Vector3(3.28,0.07,0.045),Fronts.OXBLOOD)
			k.box("painted",Vector3(2.487*s,0.483,0.049),Vector3(3.28,0.012,0.045),Fronts.OXBLOOD)
			k.box("painted",Vector3(0.894*s,1.20,0.092),Vector3(0.143,2.39,0.225),wood)
			k.box("timber",Vector3(0.845*s,1.20,-0.318),Vector3(0.062,2.40,0.622))
			k.box("painted",Vector3(0.856*s,1.194,0.22),Vector3(0.03,2.37,0.04),Fronts.OCHRE)
			k.box("stone",Vector3(0.92*s,0.14,0.157),Vector3(0.219,0.28,0.221))
			for y: float in [0.317,2.165,2.26]:
				k.box("painted",Vector3(0.916*s,y,0.119),Vector3(0.231,0.064,0.236),Fronts.OXBLOOD)
			k.rod("timber",Vector3(0.931*s,2.25,0.11),Vector3(1.118*s,2.465,0.4),0.066)
		k.box("timber",Vector3(0,2.404,0.00),Vector3(2.21,0.164,0.58))
		k.box("painted",Vector3(0,2.448,0.32),Vector3(2.296,0.153,0.128),wood)
		k.box("painted",Vector3(0,2.529,0.21),Vector3(2.38,0.052,0.494),Fronts.OXBLOOD)
		Fronts._scallops(k,Vector2(1.647,0.26),Vector3(0,2.137,0.23),wood)
		for i in 11:
			Fronts._rosette(k,Vector3(-0.989+0.1978*i,2.437,0.386),0.043 if i!=5 else 0.071,Fronts.OCHRE)
		k.box("limewash",Vector3(0,3.364,0),Vector3(8.11,0.238,0.199))
		k.box("band",Vector3(0,3.518,0.08),Vector3(8.18,0.07,0.326))
		k.box("matt",Vector3(0,2.88,0.03),Vector3(1.244,0.482,0.034),Color(0.013,0.021,0.035))
		k.box("lattice",Vector3(0,2.88,0.068),Vector3(1.266,0.492,0.04),Fronts.BARE)
		k.box("painted",Vector3(0,2.623,0.06),Vector3(1.41,0.07,0.228),Fronts.OCHRE)
		for i in 4:
			var x := -2.49+0.365*i
			k.set_at(Craft.place(x,1.86+i*0.011,0.055),func() -> void:
				if i==1:
					Things.on_peg(k,Color(0.424,0.245,0.066),0.69,1.07)
				elif i==0:
					Things.on_peg(k,Color(0.079,0.123,0.156),0.62,1.29)
				else:
					k.rod("timber",Vector3(0,0,-0.066),Vector3(0,0.025,0.079),0.014))
		k.set_at(Craft.place(2.781,0.003,0.18,Vector3(0,20,-14)),func() -> void: Things.broom(k,1.21))
		k.set_at(Craft.place(2.42,0.002,0.297),func() -> void: Things.basket(k,0.266,0.334)))
