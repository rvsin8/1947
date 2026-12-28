extends RefCounted
## The quilt-makers' lane. See the Amritsar district gazetteer, 1892–93,
## chapters IV and VI. This particular cluster of houses is fictional.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Looks := preload("res://scripts/world/detail/looks.gd")
const Washing := preload("res://scripts/world/detail/washing.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Settings := preload("res://scripts/core/settings.gd")
const DYES := [
	Color(0.034,0.094,0.184),Color(0.313,0.040,0.019),Color(0.087,0.161,0.102),
	Color(0.54,0.274,0.052),Color(0.41,0.082,0.061),Color(0.68,0.53,0.319),
]
const BACKS := [-11.90,-15.77,-19.64]


static func build(parent: Node3D) -> void:
	var k := Craft.new(328)
	_pave(k)
	_air(parent,k)
	_doors(k)
	_loom_road(parent,k)
	_above(k)
	k.hang(parent,"Kucha",47.0)


static func _pave(k: Craft) -> void:
	# Keep the crown below the player's instep. The gutter is a little
	# less than a hand wide and carries away the dye-house water.
	var rows := []
	for depth: float in [0.0,0.17,1.0,1.9,2.9,3.8,4.8,5.6,6.21,6.43,6.54,6.571,6.709,6.74,6.85,7.55,8.79,10.0,11.4,12.45,13.82,13.90]:
		var row := []
		for i in 34:
			var x := lerpf(-12.22,12.22,i/33.0)
			var y := 0.004+0.004*smoothstep(0.13,6.5,absf(depth-6.64))
			if absf(depth-6.64)<0.080:
				y = -0.018
			row.append(Vector3(x,y,-22.09+depth))
		rows.append(row)
	k.sheet("paving",rows)


static func _air(parent: Node3D,k: Craft) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 478
	for index in BACKS.size():
		var span := 23.96
		var y := 3.79+0.23*index
		var z: float = BACKS[index]
		var params := {"long":span,"high":y,"slack":0.53}
		k.slack("rope",Vector3(-span*0.5,y,z),Vector3(span*0.5,y,z),0.53,0.009)
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 9:
			# Break the line above the path to the tree in the wall.
			if i in [4,5,6] or (i==1 and index==1):
				continue
			var u := (i+0.50)/9.0
			var x := (u-0.5)*span
			var length := rng.randf_range(1.18,1.68)
			if i==3 and index==0:
				length = 1.21
			var choice: int = (i*5+index*3+(i+index)/3)%6
			var dye: Color = DYES[choice]
			dye.a = float((i+index*4)%11)/12.0
			var light := Settings.on_opengl() or Settings.picture==Settings.LIGHTEST
			var mesh := Washing._cloth(params,["",u*span,2.06,length],dye,rng,false,32 if light else 48,12 if light else 18)
			batch.append_from(mesh,0,Transform3D.IDENTITY)
			for s: float in [-1,1]:
				var across := x+s*0.917
				var on_line := across/span+0.5
				k.box("timber",Vector3(across,y-2.12*on_line*(1.0-on_line),z),Vector3(0.032,0.107,0.027),Color(1.46,1.25,0.98),Vector3(19,2,5*s))
		var cloth := MeshInstance3D.new()
		cloth.name = "OutToAir"
		cloth.mesh = batch.commit()
		cloth.material_override = Looks.of("quilted")
		cloth.position.z = z
		cloth.extra_cull_margin = 0.17
		if Settings.on_opengl():
			cloth.layers = Settings.TRIFLES
		cloth.add_to_group(Craft.SMALL)
		parent.add_child(cloth,true)


## A narrow sill below each carved opening, a reed blind or a lattice
## behind the shutters. All measurements on a front are local to its wall.
static func _recess(k: Craft,w: float,h: float,paint: Color) -> void:
	k.box("matt",Vector3(0,0,0.038),Vector3(w,h,0.063),Color(0.013,0.010,0.015))
	for side: float in [-1,1]:
		k.box("painted",Vector3(side*(w*0.5+0.045),0,0.092),Vector3(0.092,h+0.19,0.215),paint)
		k.box("painted",Vector3(side*(w*0.5+0.018),0,0.201),Vector3(0.032,h+0.19,0.027),paint*1.38)
		k.box("painted",Vector3(0,h*0.5*side+0.054*side,0.102),Vector3(w+0.33,0.12,0.24),paint)
	k.box("stone",Vector3(0,-h*0.5-0.117,0.135),Vector3(w+0.42,0.057,0.46))
	k.box("band",Vector3(0,h*0.5+0.178,0.132),Vector3(w+0.49,0.104,0.39))


static func _doors(k: Craft) -> void:
	var paints := [Fronts.GREEN,Fronts.OXBLOOD,Fronts.BLUE]
	for i in 3:
		var x := 6.0*(i-1)
		var paint: Color = paints[i]
		for s: float in [-1,1]:
			k.set_at(Craft.place(x+s*2.1,1.80,-22.01),func() -> void: _recess(k,1.05,1.12,paint))
		k.box("stone",Vector3(x,0.029,-21.71),Vector3(2.01,0.052,0.64),Color(0.89,0.8,0.71))
		k.box("stone",Vector3(x,0.014,-21.34),Vector3(2.23,0.027,0.23))
		for s: float in [-1,1]:
			k.box("band",Vector3(x+s*1.04,1.27,-21.93),Vector3(0.14,2.54,0.143))
			k.box("limewash",Vector3(x+s*1.04,0.32,-21.91),Vector3(0.218,0.62,0.235))
			k.box("painted",Vector3(x+s*1.04,2.44,-21.82),Vector3(0.24,0.143,0.283),paint)
			k.box("band",Vector3(x+s*2.08,0.251,-21.947),Vector3(1.91,0.47,0.19))
			k.box("limewash",Vector3(x+s*2.08,0.505,-21.92),Vector3(1.94,0.063,0.213))
		k.box("band",Vector3(x,2.6,-21.819),Vector3(2.45,0.11,0.49))
		# Each lintel and porch was built and repaired separately.
		if i==1:
			continue
		var wall_top := 4.52 if i==0 else 3.96
		_cornice(k,Vector3(x,wall_top-0.24,-21.96),5.99,paint)
		for modillion in 7:
			var here := Vector3(x-1.13+modillion*0.38,2.77,-21.93)
			k.box("painted",here+Vector3(0,0,0.21),Vector3(0.129,0.083,0.56),paint)
			k.rod("timber",here+Vector3(0,-0.21,0.06),here+Vector3(0,-0.03,0.44),0.039)
		k.box("parapet",Vector3(x,2.857,-21.721),Vector3(2.83,0.13,0.99))
		k.box("band",Vector3(x,2.937,-21.698),Vector3(2.94,0.045,1.055))
		if i==0:
			k.set_at(Craft.place(x,3.63,-21.99),func() -> void:
				_recess(k,1.37,0.44,Fronts.GREEN)
				k.box("lattice",Vector3(0,0,0.131),Vector3(1.38,0.48,0.041),Fronts.GREEN))
	for side: float in [-1,1]:
		for j in 3:
			var z := -11.4-4.3*j
			var paint: Color = [Fronts.OCHRE,Fronts.GREEN,Fronts.BLUE][j]
			k.set_at(Craft.place(side*12.205,1.79,z,Vector3(0,-side*90,0)),func() -> void:
				_recess(k,1.52,1.26,paint))


static func _cornice(k: Craft,at: Vector3,w: float,paint: Color) -> void:
	k.box("painted",at+Vector3(0,-0.08,0.056),Vector3(w,0.195,0.19),paint)
	k.box("limewash",at+Vector3(0,-0.19,0.038),Vector3(w,0.069,0.17))
	k.box("band",at+Vector3(0,0.08,0.103),Vector3(w,0.062,0.39))
	var count := roundi((w-0.05)/0.211)
	for i in count:
		var x := (i+0.5)/count*w-w*0.5
		k.box("band",at+Vector3(x,0.016,0.139),Vector3(0.123,0.10,0.136),Color(1.08,1.02,0.88),Vector3(0,45,0),0.0)


static func _loom_road(parent: Node3D,k: Craft) -> void:
	k.set_at(Craft.place(-12.2,0,-15.38,Vector3(0,90,0)),func() -> void:
		_cornice(k,Vector3(0,6.23,0.0),13.5,Fronts.TEAL)
		_cornice(k,Vector3(0,3.35,0),13.48,Fronts.BARE))
	k.set_at(Craft.place(-12.18,3.57,-15.68,Vector3(0,90,0)),func() -> void:
		Fronts._bay(k,Vector2(3.21,2.14),Fronts.TEAL))
	for z: float in [-11.47,-19.79]:
		k.set_at(Craft.place(-12.196,4.855,z,Vector3(0,90,0)),func() -> void:
			_recess(k,1.43,1.48,Fronts.BARE)
			k.set_at(Craft.place(0,0,0.184),func() -> void: Fronts._window(k,Vector2(1.43,1.48),Fronts.TEAL,"curtain",[51,147])))
	k.set_at(Craft.place(12.20,0,-15.69,Vector3(0,-90,0)),func() -> void:
		_cornice(k,Vector3(0,4.07,0.0),13.1,Fronts.OXBLOOD)
		_rail(k))
	Solid.box(parent,Vector3(11.49,0.30,-15.82),Vector3(1.29,0.599,4.69))
	for z: float in [-18.02,-13.35]:
		Solid.post(parent,Vector3(10.82,0,z),0.071,3.10)

## The frame at the dyer's is hung with hanks awaiting collection.
## The long empty stretch to the right has only lengths of string.
static func _rail(k: Craft) -> void:
	const RED := Color(0.387,0.037,0.013)
	const PALE := Color(0.684,0.515,0.319)
	for s: float in [-1,1]:
		var post := Vector3(2.334*s,0,1.38)
		k.box("timber",post+Vector3.UP*1.49,Vector3(0.126,2.98,0.13))
		k.box("stone",post+Vector3.UP*0.141,Vector3(0.231,0.28,0.249))
		for y: float in [0.392,2.41,2.67]:
			k.box("painted",post+Vector3.UP*y,Vector3(0.193,0.116,0.207),Fronts.OXBLOOD)
			k.box("painted",post+Vector3.UP*(y+0.076),Vector3(0.161,0.043,0.176),Fronts.OCHRE)
		k.rod("timber",post+Vector3.UP*2.21,post+Vector3(-s*0.571,2.82,0),0.059)
		k.rod("timber",post+Vector3.UP*2.26,post+Vector3(0,3.076,-0.72),0.063)
	k.box("painted",Vector3(0,2.868,1.381),Vector3(5.37,0.151,0.15),Fronts.OXBLOOD)
	for i in 12:
		var x := -2.588+i*0.47
		k.box("timber",Vector3(x,3.063,0.741),Vector3(0.073,0.112,2.05),Color.WHITE,Vector3(12,0,0))
	k.box("cane",Vector3(0,3.13,0.722),Vector3(5.47,0.058,2.04),Color(1.0,0.87,0.73),Vector3(12,0,0))
	k.box("painted",Vector3(0,2.898,1.701),Vector3(5.59,0.112,0.083),Fronts.OCHRE)
	for i in 5:
		Fronts._scallops(k,Vector2(0.922,0.305),Vector3(-1.845+i*0.923,2.551,1.404),Fronts.OXBLOOD)
		Fronts._rosette(k,Vector3(-1.838+i*0.923,2.881,1.46),0.049,Fronts.OCHRE)
	# Bench, its cross struts, and a piece of worn cotton over half the boards.
	for x: float in [-2.19,0.0,2.02]:
		for z: float in [0.18,1.159]:
			k.box("beam",Vector3(x,0.293,z),Vector3(0.117,0.57,0.117))
		k.box("timber",Vector3(x,0.135,0.63),Vector3(0.11,0.095,1.107))
	k.box("beam",Vector3(0.0,0.461,1.14),Vector3(4.42,0.17,0.056))
	for i in 6:
		k.box("timber",Vector3(-0.06,0.566,0.15+i*0.188),Vector3(4.511,0.09,0.183))
	k.set_at(Craft.place(-0.74,0.616,0.71),func() -> void:
		Things.rug(k,Vector2(2.72,1.05),[PALE,RED,PALE,Fronts.TEAL,PALE,RED,PALE]))
	# A darning needle still caught in the cotton. See Dyer.GONE.
	var tip := Vector3(0.309,0.624,1.061)
	var eye := Vector3(0.384,0.647,1.09)
	k.rod("metal",tip,eye,0.00175)
	k.ring("metal",eye,Vector3.UP,0.0033,0.0012,Color.WHITE,10,5)
	k.wire("yarn",[eye+Vector3(0.037,-0.011,-0.018),eye+Vector3(0,0.005,0),eye,
			Vector3(0.409,0.635,1.107),Vector3(0.418,0.635,1.123),Vector3(0.358,0.631,1.160),
			Vector3(0.311,0.634,1.19),Vector3(0.274,0.629,1.207),Vector3(0.192,0.622,1.213),
			Vector3(0.114,0.617,1.201),Vector3(0.043,0.611,1.192),Vector3(-0.004,0.589,1.213),
			Vector3(-0.018,0.497,1.242),Vector3(-0.028,0.439,1.239)],0.0028,Color(0.94,0.579,0.133))
	k.set_at(Craft.place(1.654,0.615,0.698,Vector3(0,12,0)),func() -> void:
		Things.folded(k,[DYES[1],DYES[5],DYES[0],DYES[5]],Vector2(0.71,0.77)))
	k.set_at(Craft.place(0.807,0.62,0.719,Vector3(0,-10,0)),func() -> void:
		Things.basket(k,0.232,0.175))
	k.set_at(Craft.place(-1.722,0.632,0.926),func() -> void: Things.pot(k,1.15,"brassware",false))
	k.set_at(Craft.place(-1.411,0.631,0.796),func() -> void: Things.tumbler(k))
	k.rod("bark",Vector3(-2.45,2.37,1.252),Vector3(2.45,2.37,1.252),0.036,Color.WHITE,12)
	for i in 13:
		var x := -1.94+i*0.304
		var height := k.rng.randf_range(0.59,0.94)
		if i in [3,9,10,11]:
			k.wire("rope",[Vector3(x,2.303,1.143),Vector3(x,2.41,1.23),Vector3(x,2.37,1.302),
				Vector3(x+0.04,2.02+k.rng.randf_range(-0.16,0.22),1.324)],0.007)
			continue
		var hue: Color = DYES[int([0,0,2,0,3,4,1,1,4,1,1,0,5][i])]
		for j in 7:
			var path := []
			for step in 27:
				var u := step*TAU/26.0
				var y := height*(1.0-cos(u))*0.5
				var drape := cos(u*3.0)*0.006+0.042*sin(u)*cos(1.0+u)
				var a := y*4.09+j*0.054
				path.append(Vector3(x+(j-3)*0.016+drape*sin(a),2.414-y,1.251+drape*cos(a)))
			k.wire("cloth",path,0.0116,hue*(0.79+0.055*j),5)
		for n in 2:
			var along := (0.22 if n==0 else 0.87)*height
			var depth := along*4.09+0.16
			k.box("cloth",Vector3(x,2.414-along,1.252),Vector3(0.198,0.023,0.068),PALE,Vector3(0,rad_to_deg(depth)-90,6.0),0.008)


static func _above(k: Craft) -> void:
	var v := Vector3(0,0,-22.0)
	_cornice(k,v+Vector3(0,6.39,0),6.1,Fronts.OXBLOOD)
	# This room is half a storey higher than its neighbour. A second
	# wall at a setback leaves a strip of terrace for drying yarn.
	k.box("wall",Vector3(14.11,5.738,-17.971),Vector3(3.35,2.694,6.81))
	k.box("parapet",Vector3(14.11,7.081,-17.97),Vector3(3.68,0.167,6.91))
	k.set_at(Craft.place(12.419,4.554,-17.973,Vector3(0,-90,0)),func() -> void:
		Fronts._bay(k,Vector2(3.1,2.056),Fronts.GREEN)
		_cornice(k,Vector3(0,2.31,0),6.87,Fronts.BARE))
	k.box("brickwork",Vector3(-6.683,5.34,-24.071),Vector3(4.16,1.554,3.41))
	k.box("stone",Vector3(-6.684,6.08,-24.07),Vector3(4.39,0.09,3.52))
	# Where the lines are tied, timber ends carry the load of the wet quilts.
	for signum: float in [-1,1]:
		for i in BACKS.size():
			var point := Vector3(signum*12.03,3.79+0.23*i,BACKS[i])
			k.box("beam",point,Vector3(0.67,0.102,0.132))
			k.box("timber",point+Vector3(signum*0.021,0.134,0),Vector3(0.069,0.327,0.072))
			k.ring("rope",point+Vector3(-signum*0.05,0,0),Vector3.RIGHT,0.111,0.013)
	# Insulators and a loose service drop over the two roof lines.
	var anchors := [Vector3(-12.0,5.714,-9.81),Vector3(-2.36,5.917,-21.916),Vector3(11.91,5.546,-18.71)]
	for j in 2:
		var ends := []
		for i in anchors.size():
			var way := Vector3.BACK if i==1 else (Vector3.LEFT if i==2 else Vector3.RIGHT)
			var at: Vector3 = anchors[i]+Vector3.UP*j*0.27-way*(0.117 if i!=2 else 0.527)
			Fronts._bracket(k,at,way)
			ends.append(at+way*0.151+Vector3.UP*0.057)
		k.slack("rust",ends[0],ends[1],0.775-j*0.123,0.008)
		k.slack("rust",ends[1],ends[2],0.962-j*0.127,0.0084)
