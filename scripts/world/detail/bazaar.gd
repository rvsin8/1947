extends RefCounted
## A small evening market beyond the railway. All coordinates here
## are relative to the centre of the road, looking south from the steps.
const Craft := preload("craft.gd")
const Things := preload("things.gd")
const Fronts := preload("fronts.gd")
const Kucha := preload("kucha.gd")
const Rail := preload("res://scripts/world/rail/station_shapes.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")
const Solid := preload("res://scripts/world/solid.gd")
const RED := Color(.49,.052,.025)
const SKY := Color(.092,.29,.427)
const WHEAT := Color(.88,.665,.324)
const LIME := Color(.935,.825,.59)
const GREEN := Color(.092,.177,.142)
const PINK := Color(.683,.278,.324)
const ROPE := Color(.742,.551,.362)
const LEFT := 6.
const BOTH := [-1.,1.]
const FRUITS := [Color(.47,.058,.035),Color(.81,.552,.058),Color(.197,.355,.044),Color(.38,.047,.073)]


static func build(parent: Node3D) -> void:
	var k := Craft.new(830)
	k.steady = true
	for d: float in BOTH:
		for i in 4:
			var z: float = [37.715,42.805,48.0355,53.6655][i]
			var width: float = [4.31,5.87,4.59,6.67][i]
			var high := 4.437+1.243*sin(i*4.735+d)
			k.here = Craft.place(LEFT*d,.0,z,Vector3(.0,-90.*d,.0))
			var ink: Color = [Fronts.GREEN,Fronts.TEAL,Fronts.OCHRE,Fronts.BLUE][(i+int(d)+4)%4]
			Kucha._cornice(k,Vector3(.0,high-.22,.0),width-.08,ink)
			for dir: float in BOTH:
				k.box("stone",Vector3(dir*(width*.5-.133),1.607,.063),Vector3(.27,3.214,.162),LIME)
				k.box("limewash",Vector3(dir*(width*.5-.133),3.221,.081),Vector3(.341,.093,.281))
			if high>5.16:
				k.set_at(Craft.place(.0,2.91,.021),func() -> void: Fronts._bay(k,Vector2(width*.69,1.81),ink))
			elif high>4.46:
				k.set_at(Craft.place(.07,3.27,.03),func() -> void: Fronts._window(k,Vector2(1.72,1.09),ink,"screen",[15.,53.]))
	k.here = Transform3D.IDENTITY
	k.hang(parent,"TheUpperStoreys",78.)
	_shelter(parent)
	_stalls(parent)
	_hanging(parent)
	_groups(parent)


static func _shade(width: float, depth: float, row: int, along: float) -> Vector3:
	var t := float(row)/19.
	var sag := sin((along+.5)*PI)
	var h := lerpf(3.03,2.47,t)-.19*sin(t*PI)
	h -= (.17+.082*t)*sag
	h += .022*sin(27.*along+.7*t)+.015*cos(along*51.)
	return Vector3(width*along,h,depth*t)


static func _shelter(parent: Node3D) -> void:
	var k := Craft.new(134)
	k.steady = true
	for row in [[-1.,40.7,4.821,2.834,RED,LIME],[-1.,46.627,5.334,3.414,SKY,WHEAT],
			[-1.,52.85,4.725,2.56,WHEAT,GREEN],[1.,42.116,4.768,2.872,LIME,RED],
			[1.,53.450,5.363,2.787,RED,PINK]]:
		var d: float = row[0]
		var w: float = row[2]
		var depth: float = row[3]
		k.here = Craft.place(LEFT*d,.0,row[1],Vector3(.0,-90.*d,.0))
		k.rod("timber",Vector3(-w*.5,3.058,.037),Vector3(w*.5,3.058,.037),.055)
		for s: float in BOTH:
			var land := Vector3(w*s*.5,.0,depth)
			var tip := land+Vector3(.015*s,2.67,.03)
			k.rod("bark",land,tip,.031,ROPE,7)
			k.rod("bark",Vector3(land.x,2.534,.0),tip+Vector3(.0,-.256,.0),.031,ROPE,7)
			Solid.post(parent,k.here*land,.044,2.67)
			for n in 5:
				k.ring("rope",land+Vector3.UP*(2.434+n*.015),Vector3.UP,.033,.008,ROPE,11,4)
			k.slack("rope",Vector3(land.x,3.281,.0),tip,.17,.006,ROPE)
		# Twelve separately sewn widths with a hanging scallop on each.
		for strip in 12:
			var colour: Color = row[5] if strip%6 in [0,1,5] else row[4]
			if strip%3==1:
				colour = colour.lerp(row[4],.53)
			colour *= k.rng.randf_range(.75,1.05)
			var rows := []
			for r in 23:
				var edge := []
				for n in 6:
					var v := (strip+n*.2)/12.-.5
					var p := _shade(w,depth,mini(19,r),v)
					if r>19:
						var t := (r-19)/3.
						p.y -= t*(.120+.075*sin(PI*n*.2))
						p.z += .022*sin(t*PI)+t*.044*sin(v*34.)
					edge.append(p)
				rows.append(edge)
			k.sheet("cloth",rows,colour,.0036)
			k.wire("cloth",rows.back(),.0065,LIME,4)
	k.here = Transform3D.IDENTITY
	k.hang(parent,"StripedShades",83.)


static func _stall(k: Craft,wide: float,ink: Color) -> void:
	k.box("timber",Vector3(.0,.468,.0),Vector3(wide,.083,.886))
	for s: float in BOTH:
		for d: float in BOTH:
			k.box("timber",Vector3(s*(wide*.5-.131),.217,.33*d),Vector3(.084,.44,.088))
		k.box("timber",Vector3(s*(wide*.5-.131),.18,.0),Vector3(.053,.069,.657))
	k.box("cloth",Vector3(.01,.514,.0),Vector3(wide-.044,.011,.893),ink)
	var edge := []
	for i in 6:
		var across := []
		for j in 49:
			var t := i*.2
			across.append(Vector3(.01+wide*(j/48.-.5),.512-t*.295+.024*t*sin(j*.231),
				.445+.022*t*cos(j*.897)))
		edge.append(across)
	k.sheet("cloth",edge,ink,.003)
	k.wire("cloth",edge[4],.007,LIME,5)
	k.wire("cloth",edge[5],.005,WHEAT,5)


static func _stalls(parent: Node3D) -> void:
	var k := Craft.new(1353)
	k.steady = true
	k.coarse = true
	for row in [[-1.,46.32,3.94,GREEN],[1.,42.019,3.141,RED],[-1.,52.87,3.45,SKY]]:
		var d: float = row[0]
		var p := Vector3(d*4.368,.0,row[1])
		k.here = Craft.place(p.x,.0,p.z,Vector3(.0,-90.*d,.0))
		_stall(k,row[2],row[3])
		Solid.box(parent,p+Vector3.UP*.372,Vector3(.96,.755,row[2]))
		if d>0:
			k.set_at(Craft.place(-.936,.523,.02),func() -> void: Things.weights(k))
			for i in 3:
				k.set_at(Craft.place(-.37+i*.647,.52,.0),func() -> void:
					Things.basket(k,.296,.133)
					Things.heaped(k,.237,.138,.049,26,FRUITS[i], "matt",.91))
			k.set_at(Craft.place(-1.012,.52,-.135),func() -> void: Things.jar(k,.141,.34,FRUITS[3]))
		elif p.z<48.:
			for i in 5:
				k.set_at(Craft.place(-1.526+.731*i,.521,-.07,Vector3(.0,i*4.,.0)),func() -> void:
					var inks := [LIME,SKY,RED,WHEAT,GREEN,PINK]
					for j in 1+(i%3):
						k.set_at(Craft.place(.0,.129*j,.0,Vector3(.0,j*3.,.0)),func() -> void:
							Things.folded(k,[inks[(i+j)%6],inks[(i+3)%6],inks[(i+2)%6]],Vector2(.583,.469))))
		else:
			k.set_at(Craft.place(-1.046,.519,-.02),func() -> void: Things.pot(k,1.242,"clay",false))
			for i in 4:
				k.set_at(Craft.place(-.358+.492*i,.522,.17),func() -> void: Things.bowl(k,.204))
				k.set_at(Craft.place(-.358+.492*i,.619,.17),func() -> void: Things.heap(k,.192,.101,FRUITS[i]))
			for i in 7:
				k.set_at(Craft.place(-.539+.317*i,.521,-.183),func() -> void:
					Things.jar(k,.127,.276+.077*sin(i*.57),FRUITS[i%4]))
	k.here = Transform3D.IDENTITY
	k.hang(parent,"ClothFruitAndGrain",32.)


static func _hanging(parent: Node3D) -> void:
	var k := Craft.new(47)
	k.steady = true
	k.coarse = true
	# A ladder of cotton lengths on the cloth seller's wall.
	k.here = Craft.place(-LEFT,2.227,46.367,Vector3(.0,90.,.0))
	k.rod("timber",Vector3(-2.31,0,.23),Vector3(2.31,0,.23),.034)
	for i in 5:
		k.set_at(Craft.place(-1.721+.846*i,.025,.234),func() -> void:
			Things.on_peg(k,[WHEAT,RED,GREEN,SKY,LIME][i],.93,1.464+.371*sin(i*1.2)))
	# Strings of last year's dried chillies, garlic and small measures.
	k.here = Craft.place(-LEFT,2.03,52.865,Vector3(.0,90.,.0))
	k.rod("timber",Vector3(-1.916,0,.316),Vector3(1.926,0,.316),.027)
	for i in 12:
		var fall := k.rng.randf_range(.46,.87)
		k.set_at(Craft.place(-1.61+i*.297,.0,.317),func() -> void:
			if i%3:
				Things.chillies(k,fall)
			else:
				Things.garlic(k,fall))
	k.here = Craft.place(-5.41,.0,39.073,Vector3(.0,69.,.0))
	Things.stove(k,true)
	k.set_at(Craft.place(-.277,.0,.533),func() -> void: Things.bucket(k))
	k.here = Craft.place(-4.43,.79,40.8,Vector3(.0,91.,.0))
	for i in 4:
		k.set_at(Craft.place(-.315-i*.144,.002,.15),func() -> void: Things.tumbler(k))
	k.here = Craft.place(5.243,.0,46.829,Vector3(.0,-76.,.0))
	Things.shoes(k)
	k.set_at(Craft.place(-.719,.0,.04,Vector3(.0,-37.,.0),.74),func() -> void: Things.shoes(k))
	k.here = Craft.place(5.278,.0,55.43,Vector3(.0,-139.,.0))
	Things.basket(k,.324,.261)
	Things.heaped(k,.27,.25,.075,23,FRUITS[1])
	k.set_at(Craft.place(.579,.0,.037),func() -> void: Things.pot(k,1.624,"clay",false))
	k.here = Transform3D.IDENTITY
	k.hang(parent,"OffTheLoom",27.)
	k = Craft.new(811)
	k.steady = true
	for i in 3:
		var one := Vector3(-6.,3.241,37.11+i*7.113)
		var other := Vector3(6.,3.26,39.1+i*7.351)
		k.slack("rope",one,other,.485,.012,ROPE)
		k.slack("matt",one+Vector3.UP*.316,other+Vector3.UP*.42,.34,.008,GREEN)
	for i in 7:
		var z := 55.92+6.478*i
		var on := Vector3(-6.,3.37,z+1.229)
		var to := Vector3(6.,4.34,z-1.797)
		k.slack("matt",on,to,.57,.009,GREEN)
	k.hang(parent,"Cords",59.,false)


static func _groups(parent: Node3D) -> void:
	var people := []
	var k := Craft.new(721)
	var scene := [
		["keeper",-5.32,40.46,89.],["reader",-3.3,40.405,-102.],
		["aunt",-5.342,45.63,66.],["girl_up",-3.256,46.19,-93.],["mother",-3.061,47.21,-125.],
		["keeper",5.42,42.33,-93.],["reader",3.357,41.46,81.],
		["elder_up",-5.375,53.24,101.],["lampman",-3.171,53.162,-95.],
		["mother",3.567,55.166,79.],["girl_up",4.661,55.329,-108.],
		["keeper",3.991,66.787,79.],["reader",5.282,66.346,-59.],
		["aunt",-3.644,73.46,108.],["elder_up",-2.786,73.13,-75.],
		["mother",4.2,90.47,-49.],["father",3.29,91.34,131.]]
	for visitor in scene:
		var dye := Color(k.rng.randf_range(-.214,.15),k.rng.randf_range(-.19,.07),k.rng.randf_range(-.17,.17))
		people.append([visitor[0],Vector3(visitor[1],.0,visitor[2]),visitor[3],dye])
	Crowd.gather(parent,"BuyingAndSelling",people,63.)
