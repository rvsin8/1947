extends Node3D
## Fictional link from the station road to the southern edge of the garden.
## Whole stretches of Lahore are folded into these streets. The walk takes
## real time and the clock belongs to the family. Local ground is y = 0.
const Washing := preload("res://scripts/world/detail/washing.gd")
const Looks := preload("res://scripts/world/detail/looks.gd")
const Garden := preload("lahore.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Ground := preload("res://scripts/world/detail/ground.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Solid := preload("res://scripts/world/solid.gd")
const GATE_X := -125.6
const GATE_Z := 7.0
const GARDEN := Vector3(GATE_X-Garden.WAY_IN,-Garden.GROUND,GATE_Z-69.0)
const STREET := -0.12
const WASH := [Fronts.TEAL,Fronts.BLUE,Fronts.BARE,Fronts.OCHRE,Fronts.OXBLOOD,Fronts.GREEN]
const WALK := [Vector2(-15.4,33),Vector2(-36.44,33),Vector2(-36.44,21.88),
		Vector2(-58.8,21.88),Vector2(-75.5,23.16),Vector2(-82.8,23.16),
		Vector2(-125.6,23.16),Vector2(-125.6,5.42)]
const ROUTE := [Rect2(-38.26,31.6,18.85,2.77),Rect2(-38.26,20.11,3.49,14.35),
		Rect2(-60.0,20.11,25.2,3.51),Rect2(-82.2,14.0,23.42,15.8),
		Rect2(-127.53,20.96,45.7,4.46),Rect2(-127.53,5.3,3.87,20.0)]
var garden: Garden
var _done := 0
var _tasks: Array[Callable] = []


static func local_to_world(local: Vector3) -> Vector3:
	return Vector3(GARDEN.x+local.z,STREET+GARDEN.y+local.y,GARDEN.z-local.x)


static func valid(at: Vector3) -> bool:
	# Narrow bounds for the new space. Never accept a point in the strip
	# between the railway and the city, or beyond the walls of the study.
	var p := Vector2(at.x,at.z)
	if absf(at.y-STREET)<0.55:
		for r: Rect2 in ROUTE:
			if r.grow(.16).has_point(p):
				return true
	var q := Vector2(GARDEN.z-at.z,at.x-GARDEN.x)
	# The way up to the mosque's gate begins inside the garden, so ask about it first.
	if Rect2(-10.1,153.0,20.2,29.0).has_point(q):
		return at.y>=STREET-.09 and at.y<4.45
	if Rect2(-69.7,175.5,259.0,177.0).has_point(q):
		return at.y>=STREET-.09 and at.y<STREET+1.44
	return Rect2(-81,-40,162,202).has_point(q) and at.y>3.49 and at.y<4.45


func begin() -> void:
	name = "WayToTheGarden"
	position.y = STREET
	# This first court and its entrance are visible from the station.
	_entrance()
	_tasks = [_bend, _road, _east, _well, _west, _bazaar, _arches, _end, _shade, _garden]


func approach(at: Vector3, restoring := false) -> void:
	if at.x > -8.0:
		return
	# Prepare around a corner. The long walk to the next turning gives the
	# world time to put each section up and avoids building it for every player.
	var need := 1 if at.z > 23. and at.z < 36. else 0
	if at.x < -16.0 and at.z < 40.0:
		need = 4
	if at.x < -34.0 and at.z < 36.0:
		need = 9
	if at.x < -66.0:
		need = _tasks.size()
	if restoring and at.x < -20.0 and at.z < 38.0:
		need = _tasks.size()
	while _done<need:
		_tasks[_done].call()
		_done += 1
		if not restoring:
			break


func _garden() -> void:
	garden = Garden.new()
	garden.open_south = true
	garden.rotation.y = PI/2.0
	garden.position = GARDEN
	add_child(garden)


func _ground(bounds: Rect2) -> void:
	var p := bounds.get_center()
	var feet := func(q: Vector2) -> Array:
		var away := 9.0
		for i in range(1,WALK.size()):
			away = minf(away,q.distance_to(Geometry2D.get_closest_point_to_segment(q,WALK[i-1],WALK[i])))
		var wet := exp(-q.distance_squared_to(Vector2(-68.7,18.1))*0.32)
		var echo := sin(q.x*1.3+0.7)*cos(q.y*1.1)
		return [.020+.012*echo+.006*sin(q.x*3.7+q.y*2.9),
			Color(.76*wet,1.-smoothstep(.48,2.9,away),.57*smoothstep(.9,3.55,away),1)]
	Ground.stretch(self,"Walk",bounds,.47,feet)
	# The collision floor already extends 60 metres on either side of home.
	if p.x-bounds.size.x*.5 < -60.:
		Solid.box(self,Vector3(p.x,-.38,p.y),Vector3(bounds.size.x,.76,bounds.size.y))


## A line of frontage, from the western or northern end. +Z is out.
func _row(k: Craft, a: Vector2, b: Vector2, turn: float, count: int, seed_offset: int) -> void:
	var direction := a.direction_to(b)
	var span := a.distance_to(b)/count
	for i in count:
		var id := i+seed_offset
		var foot := a+direction*(i+.5)*span
		var t := Craft.place(foot.x,0.,foot.y,Vector3(0,turn,0))
		var high := 3.38+.36*sin(id*7.13)+(2.64 if id%4 in [0,1] else 0.0)
		var paint: Color = WASH[(id*13+id/4)%WASH.size()]
		var depth := 3.06 + .24*cos(id*2.1)
		var size := Vector3(span+.025,high,depth)
		var wall := t * Craft.place(0,high*.5,-depth*.5)
		Solid.masonry(self,wall.origin,size,wall.basis.get_euler().y)
		var side := 1. if id%2 else -1.
		var door := 0.0 if span<4.6 else side*span*.21
		var openings := [["door",door]]
		if span>=4.6:
			openings.append(["window",-door])
		if high>5.:
			openings.append(["window",0,3.78])
		k.here = t*Craft.place(0,0,-depth*.5)
		Factory._shape_house(k,{"size":size,"openings":{Craft.FRONT:openings},
			"beams":[Craft.FRONT],"parapet":.6+.12*sin(id*2.),
			"eave":id%5==2})
		k.here = t*Craft.place(door,0,0)
		if id%4==1:
			Fronts._panel_door(k,Vector2(1.24,2.08),paint,"arch")
		else:
			_door(k,paint,id)
		if span>=4.6:
			k.here = t*Craft.place(-door,1.67,0)
			Fronts._window(k,Vector2(.66,.84),paint,"screen",[151.,172.])
		if high>5.:
			if id%4==0:
				k.here = t*Craft.place(0,3.06,0)
				Fronts._bay(k,Vector2(2.43,1.96),paint)
			else:
				k.here = t*Craft.place(0,4.2,0)
				Fronts._window(k,Vector2(.66,.84),paint,"curtain",[93.,161.])
		k.here = Transform3D.IDENTITY


static func _door(k: Craft, paint: Color, id: int) -> void:
	for s in [-1.,1.]:
		k.box("painted",Vector3(s*.67,1.08,.036),Vector3(.137,2.17,.148),paint)
		for i in 5:
			var x: float = s*(i+.5)*.12
			k.box("painted",Vector3(x,1.04,.017),Vector3(.119,2.08,.071),
				paint.lerp(Fronts.BARE,.07+.17*sin(i*3.1+id)))
		for y in [.37,1.19,1.853]:
			k.box("painted",Vector3(s*.303,y,.071),Vector3(.55,.105,.061),paint*.85)
		k.ring("iron",Vector3(s*.109,1.007,.116),Vector3.BACK,.064,.009)
	k.box("painted",Vector3(0,2.156,.045),Vector3(1.633,.178,.169),paint)
	k.box("parapet",Vector3(0,.067,.139),Vector3(1.56,.13,.37))


func _entrance() -> void:
	_ground(Rect2(-38.6,31.38,12.6,3.27))
	var k := Craft.new(123)
	k.steady = true
	_row(k,Vector2(-34.86,31.61),Vector2(-25.86,31.61),0,2,7)
	_row(k,Vector2(-38.28,34.32),Vector2(-25.32,34.32),180,2,4)
	# There is a peepal in a yard behind this low wall.
	k.box("wall",Vector3(-22.95,1.16,31.43),Vector3(6.1,2.32,.4))
	k.box("parapet",Vector3(-22.95,2.31,31.43),Vector3(6.26,.11,.54))
	Solid.masonry(self,Vector3(-22.95,1.16,31.43),Vector3(6.1,2.32,.4))
	k.here = Craft.place(-20.3,0,33,Vector3(0,90,0))
	_bridge(k,2.85,Fronts.BLUE)
	k.hang(self,"BlueTurn",78.)


func _bend() -> void:
	_ground(Rect2(-38.63,19.91,4.14,11.47))
	var k := Craft.new(197)
	k.steady = true
	_row(k,Vector2(-38.21,23.49),Vector2(-38.21,34.47),90,2,11)
	_row(k,Vector2(-34.81,20.08),Vector2(-34.81,31.66),-90,2,27)
	k.here = Craft.place(-37.79,.02,28.5,Vector3(0,84,0))
	Things.bicycle(k)
	k.here = Craft.place(-34.99,.032,26.4,Vector3(0,19,0))
	Things.basket(k,.257,.36)
	k.hang(self,"Bicycle",62.)


func _road() -> void:
	_ground(Rect2(-59.3,19.91,20.67,3.91))
	var k := Craft.new(333)
	k.steady = true
	_row(k,Vector2(-59.,20.16),Vector2(-34.79,20.16),0,4,17)
	_row(k,Vector2(-59.,23.55),Vector2(-38.19,23.55),180,3,21)
	k.here = Craft.place(-53.615,.023,20.36)
	for i in 3:
		k.set_at(Craft.place(.39*i,0.,0.),func() -> void: Things.pot(k,.84+.13*i,"clay" if i!=1 else "brassware",false))
	k.hang(self,"ThreePots",60.)


func _east() -> void:
	var k := Craft.new(177)
	k.steady = true
	_row(k,Vector2(-59.,14.04),Vector2(-59.,20.18),-90,1,19)
	_row(k,Vector2(-59.,23.5),Vector2(-59.,29.7),-90,1,63)
	_row(k,Vector2(-82.09,14.12),Vector2(-58.93,14.12),0,4,6)
	_row(k,Vector2(-82.09,29.66),Vector2(-58.93,29.66),180,3,32)
	k.hang(self,"Makers",80.)


func _well() -> void:
	_ground(Rect2(-82.13,13.83,22.83,16.19))
	var k := Craft.new(457)
	k.steady = true
	var at := Vector3(-68.56,.026,18.49)
	k.here = Transform3D(Basis.IDENTITY,at)
	k.turned("brickwork",Transform3D.IDENTITY,[[1.04,0],[1.04,.108],[.786,.12],[.78,.81],[.56,.81],[.55,0]],32)
	k.turned("parapet",Transform3D.IDENTITY,[[.79,.77],[.82,.789],[.809,.886],[.58,.882],[.56,.785]],32)
	k.turned("matt",Transform3D.IDENTITY,[[.56,.19],[0,.19]],32,Color(.016,.029,.033))
	for s in [-1.,1.]:
		k.box("timber",Vector3(s*.696,1.53,0),Vector3(.15,1.57,.14))
		k.rod("timber",Vector3(s*.69,1.84,0),Vector3(s*.399,2.25,0),.055)
	k.box("timber",Vector3(0,2.296,0),Vector3(1.79,.158,.17))
	k.ring("iron",Vector3(0,2.012,0),Vector3.RIGHT,.132,.018)
	k.wire("rope",[Vector3(0,.2,-.13),Vector3(0,2.02,-.13),Vector3(0,2.13,0),
		Vector3(0,2.04,.13),Vector3(0,.91,.59),Vector3(0,.34,.95)],.011)
	k.set_at(Craft.place(0,.114,.898),func() -> void: Things.pot(k,1.2,"brassware",false))
	Solid.post(self,at,.85,1.4)
	k.here = Transform3D.IDENTITY
	for x in [-79.14,-62.32]:
		var tree := Factory.create("tree",{"tall":8.3,"spread":3.0,"seed":2 if x<-70 else 1})
		tree.position = Vector3(x,0.,25.85)
		add_child(tree)
		Solid.post(self,tree.position,.36,4.)
		k.turned("parapet",Craft.place(x,.015,25.85),[[.991,0],[.995,.43],[.53,.43],[.53,0]],20)
		Solid.post(self,tree.position,1.,.445)
	k.hang(self,"DrawWater",87.)


func _west() -> void:
	var k := Craft.new(124)
	k.steady = true
	_row(k,Vector2(-82.,14.07),Vector2(-82.,21.05),90,1,15)
	_row(k,Vector2(-82.,25.29),Vector2(-82.,29.71),90,1,33)
	for i in 7:
		k.here = Craft.place(-68.72+i*.58,2.808,14.68)
		Things.skein(k,WASH[i%6]*1.67,.7+.21*sin(i*4.1))
	k.here = Transform3D.IDENTITY
	k.rod("timber",Vector3(-69.14,2.81,14.68),Vector3(-64.82,2.81,14.68),.026)
	for x in [-68.84,-65.15]:
		k.rod("timber",Vector3(x,2.81,14.718),Vector3(x,2.81,14.03),.045)
	_drying(k)
	k.hang(self,"Colours",73.)


## Bolts of furnishing cotton outside the printers' house. The
## narrowest piece carries the same long tail as the block in use.
func _drying(k: Craft) -> void:
	var at := Vector3(-73.68,0.,15.39)
	var long := 6.08
	var h := 2.745
	var slack := .187
	var rope := []
	k.here = Transform3D(Basis.IDENTITY,at)
	for i in 31:
		var u := i/30.
		rope.append(Vector3(long*(u-.5),h-4.*slack*u*(1.-u),.0))
	k.wire("rope",rope,.009)
	for dir in [-1.,1.]:
		var tip := Vector3(long*.5*dir,h,.0)
		k.rod("timber",tip+Vector3(0,-.051,-1.37),tip+Vector3(0,-.051,.156),.045)
		k.rod("timber",tip+Vector3(0,-.752,-1.37),tip+Vector3(0,-.088,-.215),.033)
		for j in 5:
			k.ring("rope",tip+Vector3(0,-.051,j*.017-.027),Vector3.BACK,.052,.009)
		k.wire("rope",[tip+Vector3(.03,-.013,-.009),tip+Vector3(.057,-.198,.012),
			tip+Vector3(.032,-.255,.072),tip+Vector3(.038,-.326,.061)],.009)
	var p := {"long":long,"high":h,"slack":slack}
	var cloths := [
		["indigo",.635,.94,1.493,0],["quilt",1.623,.87,1.854,0],
		["turmeric",2.364,.494,1.31,1],["quilt",3.385,1.359,1.75,0],
		["madder",4.847,1.17,1.51,0],["indigo",5.781,.408,1.12,1]]
	var stamped: ShaderMaterial = Looks.of("line_print_dark").duplicate()
	stamped.set_shader_parameter("plate",preload("res://assets/prints/birds.svg"))
	stamped.set_shader_parameter("trailing_bird",true)
	for i in cloths.size():
		var c: Array = cloths[i]
		var look: Array = Washing.DYES[c[0]][c[4]]
		var sheet := MeshInstance3D.new()
		sheet.name = "Length"
		sheet.mesh = Washing._cloth(p,c,look[0],k.rng,24,17)
		sheet.material_override = stamped if i==1 else Looks.of("line_cloth" if i==3 else look[1])
		sheet.position = at
		sheet.visibility_range_end = 48.
		sheet.visibility_range_end_margin = 3.
		add_child(sheet)
	k.here = Transform3D.IDENTITY


func _bazaar() -> void:
	_ground(Rect2(-127.8,20.81,45.67,4.84))
	var k := Craft.new(3334)
	k.steady = true
	_row(k,Vector2(-103.,21.),Vector2(-81.94,21.),0,3,62)
	_row(k,Vector2(-103.,25.33),Vector2(-81.94,25.33),180,4,54)
	for i in 4:
		k.here = Craft.place(-89.88-.59*i,.022,24.97)
		Things.basket(k,.213,.266)
		for j in 17:
			var a := 2.4*j
			var radius := .197*sqrt(j/17.)
			k.lump("matt",Vector3(radius*sin(a),.302-.051*radius/.197,radius*cos(a)),Vector3(.054,.052,.048),
				Color(.73,.35,.042).lerp(Color(.24,.253,.051),k.rng.randf()),7)
	k.hang(self,"Fruit",77.)


func _arches() -> void:
	var k := Craft.new(3283)
	k.steady = true
	_row(k,Vector2(-123.86,21.),Vector2(-103.,21.),0,3,65)
	_row(k,Vector2(-127.5,25.33),Vector2(-103.,25.33),180,4,68)
	for x in [-93.6,-117.8]:
		k.here = Craft.place(x,0,23.16,Vector3(0,90,0))
		_bridge(k,4.46,Fronts.OXBLOOD if x>-105. else Fronts.BARE)
	k.hang(self,"UpperRooms",84.)


func _end() -> void:
	_ground(Rect2(-127.8,6.86,4.29,13.95))
	var k := Craft.new(938)
	k.steady = true
	_row(k,Vector2(-127.46,6.73),Vector2(-127.46,25.33),90,3,31)
	_row(k,Vector2(-123.83,6.73),Vector2(-123.83,21.07),-90,2,29)
	k.here = Craft.place(GATE_X,0,7.34)
	_bridge(k,4.4,Fronts.GREEN)
	k.hang(self,"LastBend",67.)


func _shade() -> void:
	var k := Craft.new(475)
	# A length of printed cotton has come loose at the west end.
	for i in 4:
		var rows := []
		for j in 14:
			var line := []
			var u := j/13.
			for m in 15:
				var v := m/14.
				var x := -104.6-3.57*i-3.48*v
				var drop := .13*sin(PI*v)+(.76 if i==3 else .26)*sin(PI*u)
				line.append(Vector3(x,3.83-drop+.042*cos(v*38+u),20.97+4.39*u))
			rows.append(line)
		k.sheet("awning",rows,Color(.51,.32,.184) if i%2 else Color(.271,.115,.079))
	k.hang(self,"Shade",66.,false)


static func _bridge(k: Craft, span: float, paint: Color) -> void:
	k.box("wall",Vector3(0,4.21,0),Vector3(span+.15,2.64,1.59))
	k.box("parapet",Vector3(0,5.63,0),Vector3(span+.33,.214,1.91))
	for i in 6:
		k.box("timber",Vector3(0,2.91,(i-2.5)*.269),Vector3(span,.168,.157))
	for i in [-1,1]:
		k.set_at(Craft.place(0,4.11,.8*i,Vector3(0,90.-90.*i,0)),func() -> void:
			k.box("matt",Vector3(0,0,.012),Vector3(1.51,1.35,.072),Color(.034,.023,.019))
			Fronts._window(k,Vector2(1.52,1.37),paint,"screen",[145.,152.]))
		k.box("painted",Vector3(span*.464*i,1.472,0),Vector3(.21,2.949,1.5),paint)
		k.box("parapet",Vector3(span*.465*i,.176,0),Vector3(.327,.35,1.71))
		for z in [-.7,.7]:
			k.rod("timber",Vector3(span*.456*i,2.27,z),Vector3(span*.296*i,2.91,z),.086)
