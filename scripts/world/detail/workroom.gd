extends RefCounted
## On the side of the yard with the longest light, a rail for cloth and
## a little bench. The work is still in progress when the door opens.
const Dyer := preload("res://scripts/story/dyer.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const RED := Color(0.36,0.036,0.023)
const ROSE := Color(0.67,0.095,0.114)
const ECRU := Color(0.76,0.61,0.41)
const LEAF := Color(0.094,0.205,0.105)
const SAFFRON := Color(0.95,0.37,0.062)
const TURMERIC := Color(0.91,0.56,0.135)
const INDIGO := Color(0.026,0.066,0.118)
const COT := Vector3(8.985,0,-25.15)


static func furnish(k: Craft) -> void:
	# Deep timber over the window and the door, with projecting ends.
	k.box("beam",Vector3(6,3.42,-31.9),Vector3(8.14,0.17,0.27))
	k.box("parapet",Vector3(6,3.66,-31.95),Vector3(8.08,0.24,0.69))
	k.box("band",Vector3(6,3.84,-31.88),Vector3(8.12,0.12,0.94))
	for i in 11:
		var x := 2.28+i*0.756
		k.box("beam",Vector3(x,3.485,-31.64),Vector3(0.145,0.143,0.87))
		k.box("timber",Vector3(x,3.157,-31.86),Vector3(0.096,0.54,0.25))
		k.rod("timber",Vector3(x,3.0,-31.88),Vector3(x,3.43,-31.3),0.069)
		k.box("timber",Vector3(x,3.03,-31.86),Vector3(0.15,0.12,0.33))
	k.box("stone",Vector3(8.01,0.054,-31.78),Vector3(1.92,0.104,0.58))
	k.box("stone",Vector3(8.01,0.025,-31.56),Vector3(2.01,0.048,0.57))
	for x: float in [7.09,8.91]:
		k.box("limewash",Vector3(x,1.23,-32),Vector3(0.155,2.47,0.32))
		k.box("band",Vector3(x,2.38,-31.91),Vector3(0.23,0.19,0.38))
	k.box("limewash",Vector3(8.0,2.56,-31.95),Vector3(2.2,0.20,0.48))
	# At the right a long shelf of bowls with the crack worked round.
	_shelf(k)
	_stool(k)
	_silks(k)


static func _shelf(k: Craft) -> void:
	var at := Vector3(6.26,1.74,-31.91)
	k.box("timber",at,Vector3(1.23,0.062,0.36))
	for side: float in [-1,1]:
		k.box("timber",at+Vector3(0.479*side,-0.188,-0.025),Vector3(0.063,0.394,0.183))
		k.box("timber",at+Vector3(0.479*side,-0.073,0.02),Vector3(0.089,0.105,0.275))
	k.set_at(Craft.place(5.955,1.777,-31.877),func() -> void: Things.pot(k,0.76,"brassware"))
	for i in 4:
		k.set_at(Craft.place(6.277,1.776+i*0.028,-31.86,Vector3(0,0,i*1.25)),func() -> void:
			Things.bowl(k,0.118,"matt",ECRU if i%2==1 else LEAF))
	k.set_at(Craft.place(6.55,1.779,-31.851),func() -> void: Things.tumbler(k))
	k.set_at(Craft.place(6.66,1.779,-31.93),func() -> void: Things.tumbler(k,0.129))
	for i in 4:
		k.set_at(Craft.place(9.41+i*0.094,2.21+sin(i*1.4)*0.08,-31.75),func() -> void: Things.chillies(k,0.75+0.04*i))
	k.box("timber",Vector3(9.59,2.21,-31.87),Vector3(0.58,0.079,0.395))
	k.set_at(Craft.place(9.38,0.01,-31.41),func() -> void: Things.pot(k,1.45,"rust",false))
	k.set_at(Craft.place(9.61,0.01,-31.16),func() -> void: Things.pot(k,0.91,"rust",false))


static func _stool(k: Craft) -> void:
	k.box("timber",Vector3(4.73,0.526,-31.167),Vector3(1.87,0.083,0.743))
	for x: float in [3.93,5.51]:
		for z: float in [-30.93,-31.42]:
			k.rod("beam",Vector3(x,0,z),Vector3(x,0.53,z),0.047)
		k.box("timber",Vector3(x,0.19,-31.173),Vector3(0.053,0.061,0.63))
	k.box("beam",Vector3(4.73,0.19,-31.19),Vector3(1.61,0.071,0.065))
	k.set_at(Craft.place(4.19,0.571,-31.19,Vector3(0,-14,0)),func() -> void:
		Things.folded(k,[INDIGO,LEAF,RED,ROSE,ECRU],Vector2(0.597,0.44)))
	k.set_at(Craft.place(5.252,0.568,-31.21),func() -> void: Things.basket(k,0.247,0.153))
	for i in 7:
		var theta := TAU*i/7.0
		var pos := Vector3(5.252+sin(theta)*0.151,0.727+k.rng.randf()*0.046,-31.21+cos(theta)*0.161)
		k.lump("yarn",pos,Vector3(0.111,0.12,0.115),[LEAF,TURMERIC,ROSE,INDIGO][i%4],14)
	var ball := Vector3(4.87,0.631,-31.07)
	k.lump("yarn",ball,Vector3.ONE*0.126,RED,14)
	k.wire("yarn",[ball,ball+Vector3(-0.07,-0.058,0.02),Vector3(4.71,0.579,-30.77),
			Vector3(4.73,0.404,-30.76),Vector3(4.75,0.301,-30.771)],0.003,RED)
	k.set_at(Craft.place(5.92,0.012,-31.245),func() -> void: Things.basket(k,0.28,0.368))


static func _silks(k: Craft) -> void:
	k.rod("timber",Vector3(2.97,2.87,-30.94),Vector3(6.875,2.87,-30.94),0.033,Color.WHITE,14)
	for x: float in [3.09,6.68]:
		k.rod("rope",Vector3(x,2.868,-30.94),Vector3(x,3.51,-31.33),0.009)
		for j in 4:
			k.ring("rope",Vector3(x+j*0.008,2.87,-30.94),Vector3.RIGHT,0.034,0.005)
	var dyes := [RED,SAFFRON,LEAF,ECRU,INDIGO,ROSE,TURMERIC]
	for i in 7:
		var x := 3.44+i*0.154 if i<3 else 5.22+i*0.158
		k.set_at(Craft.place(x,2.854,-30.94),func() -> void:
			Things.skein(k,dyes[i],0.51+0.14*cos(i*4.4)))
	# A single 2.45 by 1.23 metre shawl bent over the pole, the back
	# shorter than the front. Its lower right corner still wants a hem.
	for side: float in [-1.0,1.0]:
		var rows := []
		for row in 23:
			var v := row/22.0
			var line := []
			for col in 33:
				var u := col/32.0
				var turn := sin(u*PI*5.0+0.67*v)
				var drop := v*(1.63 if side>0.0 else 0.82)
				var folds := (0.039*turn+0.013*cos(u*38.2+v*3.7))*v
				line.append(Vector3(4.055+1.223*u-0.045*absf(turn)*v,
						2.9-drop-0.059*v*u+0.012*turn*v,
						-30.94+side*(0.047+folds+v*v*0.022)))
			rows.append(line)
		k.sheet("phulkari" if side>0.0 else "cloth",rows,RED,0.002)
	k.rod("cloth",Vector3(4.05,2.89,-30.94),Vector3(5.27,2.89,-30.94),0.046,RED,16)


## A new square, separate from both the embroidered garment and the
## corner that went to Sakina. One edge hangs over the low bench.
static func square(parent: Node3D, sequence: String, silk := "") -> Node3D:
	var k := Craft.new(365)
	k.steady = true
	var rows := []
	for fold: Vector2 in [Vector2(-0.28,0.0),Vector2(-0.061,0.001),Vector2(-0.016,0.003),Vector2(0.004,-0.005),
			Vector2(0.014,-0.018),Vector2(0.019,-0.038),Vector2(0.015,-0.09),Vector2(0.022,-0.18),Vector2(0.017,-0.25)]:
		var line := []
		for i in 17:
			var x := i/16.0 - 0.5
			line.append(Vector3(0.421*x,fold.y+0.002*cos(x*29.0),fold.x+0.005*cos(18.0*x-fold.y)))
		rows.append(line)
	k.sheet("cloth",rows,Color(0.026,0.085,0.122),0.003)
	for dy: float in [-0.045,-0.212]:
		k.rod("cloth",Vector3(-0.207,dy,0.022),Vector3(0.207,dy,0.022),0.006,RED,10)
		for i in 17:
			var a := Vector3(-0.197+i*0.024,dy+0.01,0.027)
			k.rod("yarn",a,a+Vector3.RIGHT*0.014,0.0018,TURMERIC)
	var colour: Color = Dyer.SILKS[silk].srgb_to_linear() if Dyer.SILKS.has(silk) else ECRU
	for i in sequence.length():
		var x := -0.120+0.08*i
		var dx := -0.024 if sequence[i]=="l" else 0.024
		k.wire("yarn",[Vector3(x+dx,-0.099,0.012),Vector3(x+dx,-0.099,0.031),
				Vector3(x-dx,-0.153,0.032),Vector3(x-dx,-0.153,0.011)],0.0045,colour,10)
	var cloth := k.hang(parent,"OurFourStitches")
	cloth.position = Vector3(4.828,0.581,-30.795)
	return cloth
