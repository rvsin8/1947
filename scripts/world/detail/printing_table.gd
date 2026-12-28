extends Node3D
## The printing bed and the two blocks. The bird faces the other way
## on the underside of the block. Both plates leave their own mark.
const Craft := preload("craft.gd")
const Things := preload("things.gd")
const Offer := preload("offer.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Cloth := preload("res://shaders/printers_cotton.gdshader")
const Die := preload("res://shaders/negative.gdshader")
const Birds := preload("res://assets/prints/birds.svg")
const Dust := preload("res://assets/textures/materials/noise.png")
const Weave := preload("res://assets/textures/materials/weave.webp")
const CottonNormal := preload("res://assets/textures/materials/weave_normal.jpg")
const HERE := Vector3(-73.59,-.12,17.24)
const BED := Vector3(0,.785,.19)
const AT := HERE+Vector3(0,0,.695)
const SIDES := [-1.,1.]
const COLOURS := [Color(.47,.043,.026),Color(.026,.102,.199)]
const NATURAL := Color(.85,.72,.51)
const SOUND := ["block_red","block_blue"]
const HEIGHT := .918
const PLATE := .427
const SEAT := -.237
const HAND := Vector3(.159,1.081,.717)
const REACH := [Vector3(-.351,.0,-.357),Vector3(.278,.0,-.357)]
var blocks: Array[Node3D] = []
var pads: Array[Node3D] = []
var fingers: Offer
var upper: Node3D
var lower: Node3D
var cotton: ShaderMaterial
var samples: Array[ShaderMaterial] = []
var travelling: Array[Node3D] = []
var _blue := false
var spread: Node3D
var bench: Node3D
var _last := Vector2(-1,-1)


func build() -> void:
	name = "TheTwoPrinters"
	position = HERE
	var k := Craft.new(813)
	k.steady = true
	for side in SIDES:
		for end in SIDES:
			var at := Vector3(side*.816,0,end*.33)
			k.turned("timber",Transform3D(Basis.IDENTITY,at),[[.061,0],[.057,.14],[.046,.22],
				[.041,.31],[.052,.32],[.049,.38],[.061,.39],[.063,.73]],11)
			k.box("iron",at+Vector3(0,.61,0),Vector3(.141,.093,.146))
		k.box("timber",Vector3(side*.817,.24,0),Vector3(.064,.085,.73))
		k.box("timber",Vector3(0,.664,side*.33),Vector3(1.698,.146,.059))
	k.box("timber",Vector3(0,.726,0),Vector3(1.84,.065,.839))
	k.box("cloth",Vector3(0,.771,0),Vector3(1.798,.024,.808),Color(.537,.423,.263))
	# A strip of waste and two spots of old ink are left on the packing.
	for i in 2:
		var side: float = SIDES[i]
		for j in 19:
			var x := side*k.rng.randf_range(.352,.757)
			var z := k.rng.randf_range(-.24,.29)
			var radius := k.rng.randf_range(.003,.014)
			k.turned("matt",Craft.place(x,.7834,z),[[radius,0],[0,.0002]],7,
				COLOURS[i].lerp(NATURAL,k.rng.randf_range(.03,.38)))
		for j in 3:
			k.box("cloth",Vector3(PLATE*side,.805+.044*j,SEAT),Vector3(.314,.044,.258),
				[COLOURS[i]*.73,NATURAL,Color(.257,.098,.035)][j],
				Vector3(0,k.rng.randf_range(-2.,2.),0),.01)
	k.here = Craft.place(.75,.787,-.235)
	Things.bowl(k,.094)
	k.here = Craft.place(-.737,.787,.175)
	Things.pot(k,.74,"clay",false)
	k.here = Craft.place(.301,.024,.095)
	Things.basket(k,.233,.34)
	k.here = Craft.place(-.53,.022,.321)
	Things.shoes(k)
	bench = k.hang(self,"Press",39.)
	Solid.masonry(self,Vector3(0,.39,0),Vector3(1.848,.79,.832))
	for i in 2:
		samples.append(_length(i))
		travelling.append(_bundle(i))
		blocks.append(_make_block(i))
		pads.append(_pad(i))
		rest(i)
	spread = _spread()
	spread.visible = false
	fingers = Offer.new(true,true)
	add_child(fingers)
	upper = Offer.sleeve(self,true)
	lower = Offer.sleeve(self,false)
	upper.hide()
	lower.hide()


func _spread() -> Node3D:
	var k := Craft.new(529)
	k.steady = true
	var rows := []
	for j in 21:
		var z := (j/20.0-.5)*.376
		var row := []
		for i in 25:
			var x := (i/24.0-.5)*.48
			var loose := smoothstep(.20,.237,absf(x))+smoothstep(.151,.19,absf(z))
			var arc := .0032*(1.-smoothstep(0,.03,absf(x)))+.0025*loose*(sin(x*55.+z*25.)+.83)
			row.append(Vector3(x,arc,z))
		rows.append(row)
	k.sheet("cloth",rows,NATURAL,.001)
	var sheet := k.hang(self,"MothersCloth",15.,false)
	sheet.position = BED
	cotton = _material()
	sheet.get_node("cloth").material_override = cotton
	return sheet


func _material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Cloth
	mat.set_shader_parameter("birds",Birds)
	mat.set_shader_parameter("flecks",Dust)
	mat.set_shader_parameter("weave",Weave)
	mat.set_shader_parameter("thread",CottonNormal)
	return mat


func _length(i: int) -> ShaderMaterial:
	var k := Craft.new(634+i)
	k.steady = true
	var rows := []
	# A return across the bed beneath the front of the stack.
	for j in 24:
		var p := Vector2(-.127,.0)
		if j<13:
			p.x += j*.021
		elif j<19:
			var a := (j-12)*PI/6.
			p = Vector2(.125+sin(a)*.019,-.066*(1.-cos(a)))
		else:
			p = Vector2(.125-(j-18)*.03,-.132)
		var row := []
		for l in 17:
			var x := (l-8)*.02
			var sag := .005*smoothstep(.1,.16,absf(x))*sin(j*.35+i)
			row.append(Vector3(x,p.y+sag,p.x))
		rows.append(row)
	k.sheet("cloth",rows,NATURAL,.001)
	var made := k.hang(self,"LastLength",21.,false)
	made.position = Vector3(SIDES[i]*PLATE,HEIGHT,SEAT)
	var mat := _material()
	mat.set_shader_parameter("extent",Vector2(.32,.676))
	mat.set_shader_parameter("feed",.0)
	mat.set_shader_parameter("places",Vector2(.5,-1.) if i==0 else Vector2(-1.,-1.))
	made.get_node("cloth").material_override = mat
	return mat


func at_bench(i: int, working: bool, in_hand: bool) -> void:
	if i==1 and working and not _blue:
		_blue = true
		samples[i].set_shader_parameter("places",Vector2(-1.,.5))
	if not in_hand:
		blocks[i].visible = working
	pads[i].visible = working
	travelling[i].visible = not working and not in_hand


## The ties meet at the raised hand. The second hand cradles the
## block wrapped in cloth so the dye stays off the dupatta.
func _bundle(i: int) -> Node3D:
	var k := Craft.new(814+i)
	k.steady = true
	var colour: Color = COLOURS[i].lerp(NATURAL,.173)
	k.box("cloth",Vector3.ZERO,Vector3(.192,.151,.165),colour,Vector3.ZERO,.036)
	var over := colour.lerp(NATURAL,.29)
	for side in SIDES:
		var z: float = .072*side
		k.box("cloth",Vector3(.0,.006,z),Vector3(.162,.141,.026),over,Vector3(.0,.0,5.*side),.012)
		for j in 4:
			k.box("cloth",Vector3(-.058+.006*j,.006,z*1.19),Vector3(.003,.131,.005),COLOURS[i],
				Vector3(.0,.0,4.*side),.001)
	for j in [-.046,.042]:
		k.wire("rope",[Vector3(j,.067,-.079),Vector3(j,-.052,-.086),Vector3(j,-.074,-.065),
			Vector3(j,-.076,.051),Vector3(j,-.066,.079),Vector3(j,-.041,.088),
			Vector3(j,.049,.088),Vector3(j,.077,.06),Vector3(j,.077,-.062),
			Vector3(j,.067,-.079)],.0033)
		k.wire("rope",[Vector3(j,.079,.058),Vector3(j*.35,.123,.013),Vector3(.0,.142,-.03),
			Vector3(j*.79,.111,-.047),Vector3(j,.074,-.062)],.004)
	k.lump("rope",Vector3(.0,.134,-.022),Vector3(.017,.013,.017),NATURAL,9)
	var package := k.hang(self,"InCotton",16.)
	package.visible = false
	return package


func _pad(i: int) -> Node3D:
	var k := Craft.new(18+i)
	k.steady = true
	k.box("timber",Vector3(0,-.025,0),Vector3(.219,.102,.204))
	k.box("brassware",Vector3(.0,-.039,0),Vector3(.222,.007,.206))
	k.box("cloth",Vector3(0,.031,0),Vector3(.196,.023,.18),COLOURS[i],Vector3.ZERO,.008)
	for side in SIDES:
		k.box("timber",Vector3(0,.03,.094*side),Vector3(.221,.02,.012),COLOURS[i].lerp(NATURAL,.26))
		k.box("timber",Vector3(.103*side,.03,0),Vector3(.012,.02,.184))
	for j in 63:
		var a := k.rng.randf_range(-.091,.091)
		var b := k.rng.randf_range(-.08,.08)
		k.lump("matt",Vector3(a,.042,b),Vector3(.003,.0012,.006),COLOURS[i]*k.rng.randf_range(.4,1.5),5)
	var piece := k.hang(self,"BlockPad",14.)
	piece.position = Vector3(PLATE*SIDES[i]-.277,.861,SEAT)
	return piece


func _make_block(i: int) -> Node3D:
	var k := Craft.new(499+i)
	k.steady = true
	k.box("timber",Vector3(0,.022,0),Vector3(.137,.038,.137))
	k.box("matt",Vector3(0,.0064,0),Vector3(.131,.005,.131),COLOURS[i].lerp(Color(.27,.136,.058),.71))
	k.turned("timber",Transform3D.IDENTITY,[[.047,.04],[.041,.052],[.032,.06],
		[.033,.089],[.041,.104],[.04,.114],[.028,.119],[0,.12]],32,Color(.83,.71,.63))
	k.ring("brassware",Vector3(0,.053,0),Vector3.UP,.039,.0029)
	k.ring("brassware",Vector3(0,.11,0),Vector3.UP,.04,.002)
	for side in SIDES:
		k.rod("matt",Vector3(.056*side,.041,-.057),Vector3(.056*side,.041,.056),.00129,COLOURS[i])
		k.rod("matt",Vector3(-.056,.041,side*.057),Vector3(.056,.041,side*.057),.00129,COLOURS[i])
	# Two different numbers of pegs are legible without colour.
	for j in i+1:
		k.rod("brassware",Vector3(.0,.115,.014*j),Vector3(.0,.122,.014*j),.0046,Color.WHITE,12)
	var wood := k.hang(self,["FromLahore","FromAmritsar"][i],25.,false)
	var relief := MeshInstance3D.new()
	relief.name = "Relief"
	var plane := PlaneMesh.new()
	plane.size = Vector2(.131,.131)
	relief.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = Die
	mat.set_shader_parameter("birds",Birds)
	mat.set_shader_parameter("die",float(i))
	relief.material_override = mat
	relief.visibility_range_end = 9.
	wood.add_child(relief)
	return wood


func rest(i: int) -> void:
	blocks[i].transform = Craft.place(PLATE*SIDES[i],HEIGHT+.001,SEAT)


## One stroke starts when the pattern meets the cloth. In the
## interval the block is lifted, inked and swung back into place.
func printing(i: int, t: float, weight: float) -> Vector3:
	var touch := smoothstep(.14,.46,t)-smoothstep(.57,.88,t)
	var lift := smoothstep(.118,.248,t)-smoothstep(.374,.46,t)
	lift += smoothstep(.57,.684,t)-smoothstep(.927,1.,t)
	var at := Vector3(PLATE*SIDES[i],HEIGHT+.001,SEAT)
	at += Vector3(-.277*touch,.125*lift-.015*touch,.053*lift)*weight
	var turn := Vector3(.09*lift,.086*sin(TAU*t),-.10*lift)*weight
	blocks[i].transform = Transform3D(Basis.from_euler(turn),at)
	samples[i].set_shader_parameter("feed",smoothstep(.17,.59,t)*weight)
	samples[i].set_shader_parameter("block",Vector2(.5-.866*touch*weight,at.y-HEIGHT))
	return HERE+at+Vector3(-.008,.091,-.001)


static func lean_for(i: int, raised: float, away: float) -> Vector3:
	return REACH[i]*(1.-raised)*(1.-away)


func press(i: int, marks: Vector2, at: float, raise_hand: float, down: float, away: float) -> void:
	spread.show()
	blocks[i].show()
	if marks != _last:
		cotton.set_shader_parameter("places",marks)
		_last = marks
	var side: float = SIDES[i]
	var start := Vector3(PLATE*side,HEIGHT+.001,SEAT)
	var end := BED+Vector3(.48*(at-.5),.003,.0)
	var anchor := start.lerp(end,raise_hand)
	anchor.y += sin(raise_hand*PI)*.082+.167*raise_hand*(1.-down)
	var angle := -.18*side*sin(raise_hand*PI)
	blocks[i].transform = Transform3D(Basis(Vector3.UP,angle),anchor)
	var pull := Vector3(side*.032,.061,.249)*away
	fingers.transform = Transform3D(Basis(Vector3.UP,angle-.292),anchor+pull+Vector3(0,.014,0))
	fingers.visible = away<.985
	lower.visible = fingers.visible
	upper.visible = fingers.visible
	if fingers.visible:
		var lean := lean_for(i,raise_hand,away)
		if Settings.steady_view:
			lean.z = .0
		fingers.fit_arm(upper,lower,HERE+HAND+lean,Vector3(.76,-1.,.44))
	cotton.set_shader_parameter("block",Vector2((anchor.x/.48)+.5,anchor.y-BED.y))


func finish(i: int) -> void:
	rest(i)
	spread.hide()
	fingers.hide()
	lower.hide()
	upper.hide()
