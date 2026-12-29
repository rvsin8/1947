extends Node3D
## A fictional pocket of Amritsar. Local coordinates run north from the
## sidings, through two archways and towards a quilt-makers' courtyard.
const ArrivalWindows := preload("res://scripts/world/detail/arrival_windows.gd")
const HandMill := preload("res://scripts/world/detail/hand_mill.gd")
const Approach := preload("res://scripts/world/landmarks/rail_approach.gd")
const Footbridge := preload("res://scripts/world/landmarks/footbridge.gd")
const Doorstep := preload("res://scripts/world/detail/doorstep.gd")
const LaneBar := preload("res://scripts/world/detail/lane_bar.gd")
const Kucha := preload("res://scripts/world/detail/kucha.gd")
const Katra := preload("res://scripts/world/old_city/katra.gd")
const Mason := preload("res://scripts/world/old_city/mason.gd")
const Fabric := preload("res://scripts/world/old_city/fabric.gd")
const Workroom := preload("res://scripts/world/detail/workroom.gd")
const Player := preload("res://scripts/world/player.gd")
const Unpacked := preload("res://scripts/world/detail/unpacked.gd")
const TeaService := preload("res://scripts/world/detail/tea_service.gd")
const Ground := preload("res://scripts/world/detail/ground.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Punjabi := preload("res://scripts/language/punjabi.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Rail := preload("res://scripts/world/rail/station_shapes.gd")
const Lahore := preload("res://scripts/world/rail/station.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Journey := preload("res://scripts/story/journey.gd")
const Tea := preload("res://scripts/story/tea.gd")

const Road := preload("res://scripts/story/passage_time.gd")
const ORIGIN := Vector3(Road.CITY, 0, Road.CITY_Z)
const SLATE := Vector3(0, 1.38, 1.2)
const PUMP := Vector3(5.8, 0, -0.8)
const SHADE := Vector3(-5.0, 0, -1.7)
const ARCH := Vector3(0, 0, -8)
const BACK := Vector3(-10, 0, -8)
const THIRD := Vector3(6, 0, -22)
const COUNTER := Vector3(6, 0, -28.4)
const STOVE := Vector3(3.02, 0.01, -27.33)
const BICYCLE := Vector3(2.56, 0, -25.54)
const WHEEL := Vector3(9.34, 0.02, -27.43)
const TRUNK := Vector3(9.25, 0, -29.33)
const BLUE := Color(0.040, 0.108, 0.181)
const FIRE := Color(0.43, 0.065, 0.046)
const HONEY := Color(0.68, 0.31, 0.066)
const MILK := Color(0.84, 0.73, 0.50)
const MOSS := Color(0.15, 0.23, 0.14)
const CHALK := Color("f6e6ba")
const ON_BOARD := {"full":"Kiran Kaur • Lahore", "first":"Kiran", "pet":"Billo", "blank":"", "":""}

var mill: HandMill
var south := Footbridge.new()
var outer := Approach.new()
var train: Train
var street_edge: StaticBody3D
var name_line: Label3D
var blue_line: Label3D
var clock_hand: Node3D
var gate: LaneBar
var back: LaneBar
var door: Node3D
var inner := Doorstep.new()
var cup: Node3D
var water: Node3D
var runner_copy: Node3D
var cup_on_step: Node3D
var ledger: Node3D
var bookmark: MeshInstance3D
var written: Node3D
var service: TeaService
var sampler: Node3D
var _made_stitches := "-"
var _street_gate: StaticBody3D
var _rear_gate: StaticBody3D
var _home_gate: StaticBody3D
var _yard_solids: Dictionary[StaticBody3D, Vector2] = {}


func build(rail: bool) -> void:
	name = "Amritsar"
	position = ORIGIN
	_rim()
	_sidings(rail)
	add_child(south)
	south.arriving_by_rail = rail
	south.build()
	add_child(outer)
	outer.build()
	_shelter()
	_fountain()
	_passages()
	_lane()
	_yard()
	Katra.reskin(self, [south.temple, train])
	_people()


func _put(asset: String, at: Vector3, yaw := 0.0, params := {}) -> Node3D:
	var item := Factory.create(asset, params)
	add_child(item)
	item.position = at
	item.rotation_degrees.y = yaw
	return item


## A block of masonry `size` large with its middle at `at`, in one of Katra's walls.
func _masonry(k: Mason, skin: Array, at: Vector3, size: Vector3) -> void:
	k.soft_box(skin[0],Transform3D(Basis.IDENTITY,at),size,{"edge":0.0 if k.coarse else 0.018,"cell":0.72,"color":skin[1],"skip":[Mason.BOTTOM]})


func _words(words: String, at: Vector3, tall: float, color := CHALK, script := -1, yaw := 0.0) -> Label3D:
	var text := Rail.letters(words, tall, color)
	if script >= 0:
		text.font = Punjabi.FACES[script]
		text.text_direction = TextServer.DIRECTION_RTL if script == 1 else TextServer.DIRECTION_LTR
		text.language = "pa_Arab" if script == 1 else "pa_Guru"
	add_child(text)
	text.shaded = false
	text.position = at
	text.rotation_degrees.y = yaw
	return text


func _rim() -> void:
	var k := Craft.new(419)
	k.box("earth", Vector3(0,-1.44,0), Vector3(260,0.24,240))
	var texture := func(p: Vector2) -> Array:
		var rain := 0.85*exp(-pow(p.distance_to(Vector2(5.42,0.07))/1.35,2))
		rain += 0.36*exp(-pow(p.distance_to(Vector2(-7.16,-5.44))/1.62,2))
		var x := absf(p.x-6*smoothstep(9.0,18.0,-p.y))
		var road := minf(x,minf(absf(p.y-5.2),absf(p.y+5.5)))
		var traffic := 1.0-smoothstep(0.42,3.25,road)
		var height := -0.012 + 0.008*sin(p.x*0.7)*cos(p.y*0.63)
		if absf(p.x)<12.7 and p.y< -8.64 and p.y> -21.82:
			height -= 0.056
		if p.x>3.5 and p.y>0.0:
			height -= 0.023*exp(-pow((absf(p.y-4.65)-0.7)/0.23,2))
		return [height,Color(0.056+rain,traffic,0.36*(1.0-traffic),1.0)]
	Ground.stretch(self,"EastSoil",Rect2(-24.0,-35.8,48,47.8),0.36,texture)
	k.box("brickwork",Vector3(0,-0.72,11.83),Vector3(48,1.3,0.34))
	Solid.box(self, Vector3(0,-0.2,-11.9), Vector3(38,0.4,47.8))
	Solid.box(self, Vector3(0,1,11.5), Vector3(38,2,0.3), 0, Solid.Layer.EDGE)
	for side: int in [-1,1]:
		if side == -1:
			street_edge = Solid.box(self, Vector3(-16,1,0), Vector3(0.5,3,26), 0, Solid.Layer.EDGE)
		else:
			Solid.box(self, Vector3(16,1,-3.9), Vector3(0.5,3,18.2), 0, Solid.Layer.EDGE)
		var trees: Array[Transform3D] = []
		for j in 14:
			trees.append(Craft.place((j-7)*7.0 + k.rng.randf_range(-3,3), -1.35, 32*side+k.rng.randf_range(-6,5), Vector3(0,j*35,0), k.rng.randf_range(0.73,1.25)))
		if side>0:
			trees = trees.filter(func(t: Transform3D) -> bool: return absf(t.origin.x-Footbridge.CROSS)>8.)
		add_child(Factory.create_grove({"tall":8.9, "seed":743}, trees))
	ArrivalWindows.finish(k, Katra.ANNEX)
	k.hang(self, "Earthwork")
	Katra.rim(self, Footbridge.CROSS)


func _sidings(rail: bool) -> void:
	var k := Craft.new(8183)
	k.box("stone",Vector3(0,-0.08,11.22),Vector3(70,0.16,1.6))
	k.box("brickwork",Vector3(0,-0.76,11.7),Vector3(70,1.22,0.5))
	var ballast := Train.RAIL-Road.CITY_GRADE-Rail.TOP
	var reach := Road.CITY-Road.RAIL_END
	for z: float in [Road.PLATFORM,Road.SIDING]:
		k.set_at(Craft.place(0,ballast,z),func() -> void: Rail.track(k,-reach,reach))
	for i in 4:
		k.set_at(Craft.place(-26+10*i,ballast,Road.SIDING),func() -> void: Rail.wagon(k,9.25,[BLUE,FIRE,MOSS,Fronts.BARE][i]))
	for x: float in [-15,-7,7,15]:
		k.set_at(Craft.place(x,0,10.25),func() -> void: Rail.post(k,4.0))
		Solid.post(self,Vector3(x,0,10.25),0.13,4)
	k.set_at(Craft.place(0,0,10.25),func() -> void: Rail.iron_roof(k,-18,18,Vector2(-2.7,4.5),Vector2(1.9,4.0)))
	for x: float in [-12,12]:
		k.set_at(Craft.place(x,0,8.1),func() -> void: Rail.bench(k,2.75))
		Solid.box(self,Vector3(x,0.37,8.1),Vector3(2.75,0.74,0.55))
	k.box("painted",Vector3(-9.5,2.27,4.6),Vector3(5.2,1.22,0.1),HONEY)
	for s: float in [-1,1]:
		k.rod("iron",Vector3(-9.5+s*2.2,0,4.6), Vector3(-9.5+s*2.2,3.0,4.6),0.067)
		Solid.post(self,Vector3(-9.5+s*2.2,0,4.6),0.085,2.9)
	_words("AMRITSAR",Vector3(-9.5,2.04,4.665),0.36,Color("17141b"))
	_words(Punjabi.SIGNS.city[0],Vector3(-10.54,2.58,4.665),0.32,Color("17141b"),0)
	_words(Punjabi.SIGNS.city[1],Vector3(-8.48,2.58,4.665),0.41,Color("17141b"),1)
	k.set_at(Craft.place(13.8,0,3.0,Vector3(0,-70,0)),func() -> void: Rail.tonga(k,Fronts.GREEN))
	Solid.box(self,Vector3(13.8,0.7,3.0),Vector3(3,1.4,1.9))
	k.hang(self,"Sidings")
	if rail:
		var engine := Train.new()
		add_child(engine)
		engine.build()
		Lahore.passengers(engine)
		receive(engine)


## Preserve the actual carriages, luggage and passengers on arrival.
func receive(engine: Train) -> void:
	train = engine
	south.arriving_by_rail = true
	var ground := Node3D.new()
	add_child(ground)
	ground.position = Vector3(Road.STOP-Road.HALT_X,-Road.CITY_GRADE,-Road.CITY_Z)
	train.reparent(ground,false)
	train.position = Vector3(0,Train.RAIL,Train.TRACK)
	train.stand_at(510)
	train._open_floor(false)


func _shelter() -> void:
	var k := Craft.new(351)
	k.steady = true
	k.set_at(Craft.place(SLATE.x,SLATE.y,SLATE.z),func() -> void: Rail.board(k,Vector2(3.24,1.48)))
	for s: float in [-1,1]:
		k.box("painted",Vector3(s*1.48,1.45,1.16),Vector3(0.095,2.9,0.13),Fronts.TEAL)
		k.box("beam",Vector3(s*1.48,0.05,1.16),Vector3(0.24,0.10,1.0))
	k.box("cloth",Vector3(0,2.72,1.8),Vector3(5.7,0.07,2.7),FIRE,Vector3(6,0,0))
	for i in 17:
		k.box("quilt",Vector3((i-8)*0.332,2.50,3.125),Vector3(0.33,0.16,0.022),FIRE if i%2 == 0 else MILK,Vector3(-8,0,0))
	for x: float in [-2.68,2.68]:
		k.rod("bark",Vector3(x,0,2.94),Vector3(x,2.70,2.94),0.035)
		Solid.post(self,Vector3(x,0,2.94),0.045,2.72)
	k.box("timber",Vector3(0,0.578,1.29),Vector3(3.52,0.035,0.28))
	k.box("matt",Vector3(-0.88,0.61,1.32),Vector3(0.09,0.016,0.012),MILK,Vector3(0,34,0))
	Solid.box(self,Vector3(0,1.13,1.18),Vector3(3.46,2.26,0.25))
	_words("LOOKING FOR",SLATE+Vector3(-0.35,0.53,0.035),0.123)
	_words(Punjabi.SIGNS.looking[0],SLATE+Vector3(0.62,0.53,0.035),0.123,CHALK,0)
	_words(Punjabi.SIGNS.looking[1],SLATE+Vector3(1.12,0.53,0.035),0.155,CHALK,1)
	for i in 3:
		k.box("matt",SLATE+Vector3(0,0.368-i*0.328,0.020),Vector3(2.97,0.009,0.003),Color(0.35,0.36,0.35))
	_words("S. Devi    /    Gujranwala",SLATE+Vector3(0,0.212,0.032),0.111)
	blue_line = _words("Sakina    /    Blue courtyard",SLATE+Vector3(0,-0.114,0.035),0.111)
	name_line = _words("",SLATE+Vector3(0,-0.441,0.036),0.117,Color("ffcf70"))
	var desk := Vector3(-2.4,0,0.1)
	_table(k,desk,1.64,0.92,0.735)
	k.set_at(Craft.place(-2.5,0.735,0.19,Vector3(0,42,0)),func() -> void: Things.ledger(k))
	var pad := Craft.new(41)
	pad.box("matt",Vector3.ZERO,Vector3(0.20,0.006,0.32),MILK)
	for j in 9:
		pad.box("matt",Vector3(0,0.0034,-0.12+j*0.029),Vector3(0.17,0.001,0.001),BLUE)
	runner_copy = pad.hang(self,"NamesOnPaper")
	runner_copy.position = Vector3(-2.12,0.741,0.0)
	k.hang(self,"Slate")
	# The indigo shelter on the west side, reached without crossing the arch.
	k = Craft.new(1444)
	for x: float in [-7.65,-3.65]:
		for z: float in [-3.75,-0.1]:
			k.rod("timber",Vector3(x,0,z),Vector3(x,2.48,z),0.047)
			Solid.post(self,Vector3(x,0,z),0.057,2.5)
	for i in 10:
		var x := -7.9+i*0.5
		k.box("cloth",Vector3(x,2.7-absf(x+5.65)*0.12,-1.94),Vector3(0.512,0.021,4.54),BLUE if i%2==0 else BLUE*1.24,Vector3(0,0,7 if i<5 else -7))
	k.box("quilt",Vector3(-5.65,2.23,0.28),Vector3(4.98,0.38,0.028),BLUE)
	for i in 22:
		k.box("cloth",Vector3(-8.02+i*0.225,2.08,0.3),Vector3(0.127,0.127,0.014),HONEY,Vector3(0,0,45))
	k.set_at(Craft.place(-5.55,0.004,-1.98),func() -> void: Things.rug(k,Vector2(3.7,2.9),[FIRE,MILK,BLUE]))
	for i in 4:
		k.set_at(Craft.place(-7.15+i*0.76,0.008,-3.08,Vector3(0,i*6,0)),func() -> void: Things.folded(k,[MILK,MOSS,FIRE,BLUE],Vector2(0.67,0.51)))
	k.set_at(Craft.place(-6.9,0,-2),func() -> void: Things.spinning_wheel(k))
	k.hang(self,"BlueAwning")
	_put("trunk",Vector3(-6.1,0,-1.18),14)
	Solid.box(self,Vector3(-6.1,0.29,-1.18),Vector3(0.87,0.58,0.55),0.24)
	cup = Tea.tumbler(self,1)
	cup.position = Vector3(-5.3,0.018,-0.87)


func _table(k: Craft, at: Vector3, wide: float, deep: float, tall: float) -> void:
	k.box("timber",at+Vector3.UP*(tall-0.034),Vector3(wide,0.068,deep))
	for x in [-1,1]:
		for z in [-1,1]:
			k.box("beam",at+Vector3(x*(wide*0.5-0.07),tall*0.5,z*(deep*0.5-0.07)),Vector3(0.088,tall-0.018,0.088))
	Solid.box(self,at+Vector3.UP*tall*0.5,Vector3(wide,tall,deep))


func _fountain() -> void:
	var k := Craft.new(371)
	k.set_at(Craft.place(PUMP.x,0.19,PUMP.z,Vector3(0,0,0),1.24),func() -> void: Things.pump(k))
	k.box("stone",PUMP+Vector3.UP*0.09,Vector3(1.32,0.20,1.60),Color(0.81,0.75,0.70))
	Solid.box(self,PUMP+Vector3.UP*0.57,Vector3(0.54,1.14,0.59))
	for i in 3:
		k.set_at(Craft.place(6.93+i*0.38,0.004,-1.33+i*0.29),func() -> void: Things.pot(k,1.6,"clay",false))
		k.set_at(Craft.place(5.03+i*0.68,0.0,-2.94),func() -> void: Things.basket(k,0.24,0.35))
	k.set_at(Craft.place(4.26,0.01,-2.3),func() -> void: Rail.lamp_post(k))
	k.hang(self,"DrinkingPlace")
	Solid.post(self,Vector3(4.26,0,-2.3),0.095,3.1)
	var tree := _put("tree",Vector3(8.9,0,-2.37),38,{"tall":8.1,"seed":83})
	Solid.post(self,tree.position,0.33,4.0)
	var stream := Craft.new(388)
	stream.rod("gloss",Vector3(0,0.85,0.28),Vector3(0,0.49,0.30),0.011,Color(0.42,0.67,0.73))
	water = stream.hang(self,"Stream")
	water.position = PUMP
	water.visible = false


func _passages() -> void:
	var k := Mason.new(869)
	k.set_at(Craft.place(0,0,-8),func() -> void:
		Rail.arcade(k,-16,16,0,4.46,0.74,[[-10,1.1,2.1,0,0.82],[0,2.0,2.45,0,1.68]],"lahori",false))
	Katra.over_the_arches(k)
	for measure: Array in [[-16,-11.1],[-8.9,-2],[2,16]]:
		var mid: float = (measure[0]+measure[1])*0.5
		var wide: float = measure[1]-measure[0]
		Solid.masonry(self,Vector3(mid,2.24,-8.37),Vector3(wide,4.5,0.74))
		k.box("painted",Vector3(mid,0.47,-7.993),Vector3(wide,0.94,0.026),Fronts.TEAL)
		k.box("band",Vector3(mid,0.987,-7.98),Vector3(wide,0.074,0.042))
	for arch: Array in [[-10,1.1,2.1,0.82],[0,2.0,2.45,1.68]]:
		var half: float = arch[1]
		for s: float in [-1,1]:
			var side: float = arch[0]+s*(half+0.18)
			k.box("limewash",Vector3(side,arch[2]*0.5,-7.92),Vector3(0.36,arch[2],0.16))
		for j in 29:
			var a := PI*(j+0.5)/29.0
			var p := Vector3(arch[0]+(half+0.18)*cos(a),arch[2]+(arch[3]+0.18)*sin(a),-7.91)
			k.box("matt",p,Vector3(0.366,PI*(half+0.18)/29.0,0.14),MILK if j%2==0 else FIRE,Vector3(0,0,rad_to_deg(a)))
	_kiosk_clock(k)
	for x: float in [5.25,11.3,-5.6,-13.18]:
		k.set_at(Craft.place(x,1.97,-7.86),func() -> void: Fronts._window(k,Vector2(1.4,1.48),Fronts.BLUE,"screen",[84,32]))
		k.box("beam",Vector3(x,1.16,-7.82),Vector3(1.74,0.11,0.44))
	k.set_at(Craft.place(11,0,-7.36,Vector3(0,14,0)),func() -> void: Things.bicycle(k))
	k.set_at(Craft.place(-13,0,-7.50),func() -> void: Things.fodder(k,0.65,0.85))
	k.hang(self,"TheTwoArches")
	gate = _barrier(ARCH,3.98)
	back = _barrier(BACK,2.18)
	_street_gate = Solid.box(self,ARCH+Vector3(0,0.85,-0.22),Vector3(4,1.7,0.20))
	_rear_gate = Solid.box(self,BACK+Vector3(0,0.85,-0.22),Vector3(2.2,1.7,0.20))
	var washing := Craft.new(818)
	washing.slack("rope",Vector3(-11.8,2.96,-7.7),Vector3(-8.13,2.96,-7.7),0.28,0.009)
	for i in 3:
		washing.set_at(Craft.place(-11.38+i*1.32,2.87 if i != 1 else 2.69,-7.7),func() -> void: Things.on_peg(washing,[MILK,BLUE,FIRE][i],1.46,1.53))
	washing.hang(self,"Shawls")


func _kiosk_clock(k: Craft) -> void:
	var at := Vector3(-3.26,3.40,-7.75)
	k.set_at(Craft.place(at.x,at.y,at.z),func() -> void: Rail.clock_face(k,0.60))
	k.set_at(Craft.place(at.x,at.y,at.z+0.032,Vector3(0,0,180)),func() -> void: Rail.clock_hand(k,0.31,0.04))
	var hand := Craft.new(117)
	Rail.clock_hand(hand,0.48,0.028)
	clock_hand = hand.hang(self,"MinuteHand")
	clock_hand.position = at+Vector3.BACK*0.06


func _barrier(at: Vector3, wide: float) -> LaneBar:
	var bar := LaneBar.new()
	add_child(bar)
	bar.build(at,wide)
	return bar


func _lane() -> void:
	var k := Mason.new(2207)
	for s: float in [-1,1]:
		var h := 6.5 if s<0 else 4.37
		_masonry(k,Katra.DARK_BRICK if s<0 else Katra.STRAW,Vector3(s*15.7,h*0.5,-15.35),Vector3(7,h,13.6))
		Solid.masonry(self,Vector3(s*15.7,h*0.5,-15.35),Vector3(7,h,13.6))
		k.set_at(Mason.face(Vector3(s*12.2,0,-15.35),-90.0*s),func() -> void:
			k.parapet(13.6,h,0.78,Katra.DARK_BRICK[0] if s<0 else Katra.STRAW[0],Katra.DARK_BRICK[1] if s<0 else Katra.STRAW[1])
			for along: float in [-6.6,-2.15,2.15,6.6]:
				k.pilaster(along,0.02,h-0.35,0.26,"lahori_kept",Katra.LIME,0.05))
		for j in 3:
			var z := -11.4-4.3*j
			k.set_at(Craft.place(s*12.00,1.79,z,Vector3(0,-s*90,0)),func() -> void:
				Fronts._window(k,Vector2(1.52,1.26),[Fronts.OCHRE,Fronts.GREEN,Fronts.BLUE][j],"curtain",[40,75]))
	for i in 3:
		var x := (i-1)*6.0
		var tint: Color = [Fronts.GREEN,Fronts.OXBLOOD,Fronts.BLUE][i]
		var tall: float = [4.55,6.7,4.0][i]
		var shrink := 0.82 if i==2 else 0.0
		for s: float in [-1,1]:
			var mid := x+s*(1.5+shrink*0.5)
			_masonry(k,[Katra.BRICK,Katra.EARTH_RED,Katra.BLUE][i],Vector3(mid,tall*0.5,-22.34),Vector3(3-shrink,tall,0.68))
			Solid.masonry(self,Vector3(mid,tall*0.5,-22.34),Vector3(3-shrink,tall,0.68))
			k.set_at(Craft.place(x+s*2.1,1.8,-21.815),func() -> void: Fronts._window(k,Vector2(1.05,1.12),tint,"screen",[66,15]))
			k.box("beam",Vector3(x+s*2.1,1.18,-21.82),Vector3(1.43,0.09,0.48))
		Katra.lane_front(k,i,x,tall,-22.0)
		if i==2:
			_masonry(k,Katra.BLUE,Vector3(x,tall*0.5+1.2,-22.34),Vector3(1.655,tall-2.40,0.68))
		k.box("band",Vector3(x,3.0,-21.94),Vector3(6.0,0.12,0.22))
		if i<2:
			k.set_at(Craft.place(x,0,-21.855),func() -> void: Fronts._panel_door(k,Vector2(1.46,2.22),tint,"arch"))
		else:
			k.set_at(Craft.place(x,0,-21.85),func() -> void: Fronts._frame(k,Vector2(1.61,2.24),tint,"panels"))
			var leaf := Craft.new(22)
			leaf.set_at(Craft.place(0.82,0,0),func() -> void: Fronts._leaves(leaf,Vector2(1.61,2.24),tint,"panels"))
			door = leaf.hang(self,"TheThirdDoor")
			inner.build(door)
			door.position = THIRD + Vector3(-0.82,0,0.15)
			_home_gate = Solid.box(self,THIRD,Vector3(1.64,4.5,0.12))
		if i == 1:
			k.set_at(Craft.place(x,4.55,-21.94),func() -> void: Fronts._bay(k,Vector2(2.80,1.95),Fronts.OCHRE))
	for s: float in [-1,1]:
		_masonry(k,Katra.WHITE,Vector3(s*11.4,2.36,-22.37),Vector3(4.8,4.72,0.75))
		k.set_at(Mason.place(s*11.4,0,-21.99),func() -> void:
			k.cornice(4.8,4.62,true,0.04,Katra.LIME)
			k.parapet(4.8,4.74,0.72,Katra.WHITE[0],Katra.WHITE[1]))
		Solid.masonry(self,Vector3(s*11.4,2.36,-22.37),Vector3(4.8,4.72,0.75))
		k.set_at(Craft.place(s*10,0,-21.2),func() -> void: Things.quern(k))
	var tree := _put("tree",THIRD + Vector3(1.06,2.13,0.28),-38,{"tall":6.45,"seed":67})
	tree.scale = Vector3.ONE*0.58
	for i in 6:
		var start := THIRD+Vector3(1.06,2.28,0.26)
		var end := start+Vector3(0.17*i-0.24,-1.45+0.2*i,-0.09)
		k.wire("bark",[start,start.lerp(end,0.5)+Vector3(0.09,0.05,0.07),end],0.009+0.002*i)
	k.hang(self,"QuiltMakersLane")
	Kucha.build(self)
	_put("trunk", Vector3(-3,0,-21.48),9)
	_put("tree",Vector3(-10.86,0,-17.82),11,{"tall":7.48,"seed":98})
	Solid.post(self,Vector3(-10.86,0,-17.82),0.34,3)


func _yard() -> void:
	mill = HandMill.new(HandMill.AMRITSAR,28.,728)
	add_child(mill)
	var k := Mason.new(998)
	for side: float in [-1,1]:
		var x := 6+side*4.3
		_masonry(k,["lahori_home",Katra.LIME*0.82],Vector3(x,2.34,-27.5),Vector3(0.61,4.68,10.1))
		Solid.masonry(self,Vector3(x,2.34,-27.5),Vector3(0.61,4.68,10.1))
		k.set_at(Mason.face(Vector3(x-0.305*side,0,-27.5),-90.0*side),func() -> void:
			k.cornice(10.1,4.40,true,0.02,Katra.LIME)
			k.coping(-5.1,5.1,4.70,0.72,-0.30))
		for i in 4:
			k.box("timber",Vector3(x-0.28*side,3.15,-23.9-2.3*i),Vector3(1.2,0.17,0.16))
		k.set_at(Craft.place(x-0.42*side,1.92,-26.7,Vector3(0,-90*side,0)),func() -> void: Fronts._window(k,Vector2(1.5,1.3),Fronts.GREEN,"blind",[42,99]))
	_masonry(k,["lahori_home",Katra.LIME*0.86],Vector3(6,2.36,-32.48),Vector3(8.2,4.72,0.72))
	Solid.masonry(self,Vector3(6,2.36,-32.48),Vector3(8.2,4.72,0.72))
	k.set_at(Mason.place(6,0,-32.12),func() -> void:
		k.cornice(8.2,4.62,true,0.04,Katra.LIME)
		k.parapet(8.2,4.74,0.70,Katra.BRICK[0],Katra.BRICK[1]))
	k.set_at(Craft.place(8.0,0,-31.95),func() -> void: Fronts._panel_door(k,Vector2(1.42,2.12),Fronts.TEAL,"arch"))
	k.set_at(Craft.place(4.56,2.0,-31.95),func() -> void: Fronts._window(k,Vector2(1.82,1.46),Fronts.OCHRE,"curtain",[22,74]))
	Doorstep.inside(k)
	Workroom.furnish(k)
	Solid.box(self,Vector3(4.73,0.27,-31.16),Vector3(1.88,0.565,0.743))
	_put("manji",Workroom.COT,90.0,{"spread":true})
	Solid.box(self,Workroom.COT+Vector3.UP*0.21,Vector3(1.095,0.46,2.04))
	k.set_at(Craft.place(5.76,0.002,-28.18),func() -> void: Things.rug(k,Vector2(3.45,2.68),[BLUE,BLUE*1.3,BLUE,MILK,BLUE,BLUE,FIRE,HONEY,BLUE,BLUE,BLUE*1.2,MILK]))
	_table(k,COUNTER,2.00,0.81,0.72)
	k.set_at(Craft.place(5.46,0.727,-28.45),func() -> void: Things.plate(k,0.18))
	# Low, narrow footprints. A child can brush past the twigs without
	# stepping into the fire and can still approach the mill from the east.
	k.set_at(Transform3D(Basis.IDENTITY, STOVE), func() -> void: Things.stove(k, true))
	_yard_solids[Solid.post(self, STOVE, 0.28, 0.305)] = Vector2(4.10, -27.32)
	var angle := deg_to_rad(68.0)
	var bike := Transform3D(Basis(Vector3.UP, angle), BICYCLE)
	k.set_at(bike, func() -> void: Things.bicycle(k))
	var frame := Solid.box(self, bike * Vector3(0, 0.44, -0.042), Vector3(1.73, 0.88, 0.20), angle)
	_yard_solids[frame] = Vector2(3.38, -25.28)
	k.set_at(Transform3D(Basis.IDENTITY, WHEEL), func() -> void: Things.spinning_wheel(k))
	var wheel := Solid.box(self, WHEEL + Vector3(0.035, 0.20, 0.018), Vector3(1.02, 0.40, 0.29))
	_yard_solids[wheel] = Vector2(8.43, -27.43)
	k.set_at(Craft.place(8.46,0.018,-23.26),func() -> void: Things.shoes(k))
	k.set_at(Craft.place(4.71,0.03,-21.5),func() -> void: Things.shoes(k))
	k.hang(self,"TheBackRoom")
	cup_on_step = Tea.tumbler(self,2)
	cup_on_step.position = THIRD + Vector3(-0.62,0.012,0.31)
	var book := Craft.new(991)
	book.set_at(Craft.place(0,0,0,Vector3(0,-10,0),1.49),func() -> void: Things.ledger(book))
	ledger = book.hang(self,"AccountBook")
	ledger.position = COUNTER + Vector3(0,0.72,0.04)
	_put("trunk", TRUNK, -46)
	var trunk := Solid.box(self, TRUNK + Vector3.UP * 0.377, Vector3(0.916, 0.754, 0.492), deg_to_rad(-46.0))
	_yard_solids[trunk] = Vector2(8.51, -28.61)
	_put("tree",Vector3(3.36,0,-30.1),31,{"tall":8.22,"seed":14})
	Solid.post(self,Vector3(3.36,0,-30.1),0.33,3)


func unpack(carried: Array[String]) -> void:
	if has_node(^"Unpacked"):
		return
	Unpacked.lay_out(self, carried)
	if "pot" in carried:
		var pot := Solid.post(self, Unpacked.PLACES.pot[0], 0.114, 0.225)
		_yard_solids[pot] = Vector2(4.10, -27.32)


## A save from before the furniture stopped feet could be inside it.
## Test against the actual solids, before the first physics tick. Allow
## contact at the edge without moving a child leaning against the trunk.
func safe_footing(flat: Vector2) -> Vector2:
	var clearance := Player.RADIUS - 0.012
	for body: StaticBody3D in _yard_solids:
		var p := body.transform.inverse() * Vector3(flat.x, 0, flat.y)
		var foot := Vector2(p.x, p.z)
		var shape := (body.get_child(0) as CollisionShape3D).shape
		if shape is CylinderShape3D and foot.length() < shape.radius + clearance:
			return _yard_solids[body]
		if shape is BoxShape3D:
			var half := Vector2(shape.size.x, shape.size.z) * 0.5
			if foot.distance_to(foot.clamp(-half, half)) < clearance:
				return _yard_solids[body]
	return flat


## The same ledger on the low table after the child has made a mark.
## Build it once. A checkpoint can put the player straight back here.
func _opened_book(entry: String) -> void:
	if written != null or entry not in Punjabi.IN_BOOK:
		return
	ledger.visible = false
	var k := Craft.new(4918)
	k.steady = true
	k.box("cloth",Vector3(0,0.004,0),Vector3(0.49,0.008,0.468),Color(0.38,0.033,0.018))
	var rule := Color(0.36,0.13,0.09)
	for side: float in [-1,1]:
		var x := side*0.116
		k.box("matt",Vector3(x,0.013,0),Vector3(0.229,0.014,0.448),Color(0.88,0.73,0.48))
		k.box("matt",Vector3(x,0.021,0),Vector3(0.227,0.002,0.443),Color(0.75,0.60,0.41))
		for i in 13:
			k.box("matt",Vector3(x,0.0226,-0.163+i*0.028),Vector3(0.217,0.0006,0.0021),rule if i==0 else Color(0.55,0.46,0.37))
		k.box("matt",Vector3(x-0.085,0.023,0),Vector3(0.0013,0.0006,0.439),rule)
	k.wire("rope",[Vector3(0,0.024,-0.21),Vector3(-0.001,0.024,0.22),Vector3(0.025,0.002,0.27)],0.002,Color(0.64,0.14,0.08))
	for i in 3:
		var x := -0.163+0.057*i
		k.wire("matt",[Vector3(x-0.016,0.024,0.084),Vector3(x-0.013,0.024,0.132),Vector3(x+0.012,0.024,0.132),Vector3(x+0.018,0.024,0.084),Vector3(x-0.016,0.024,0.084)],0.001,Color("20293c"))
	if entry=="empty":
		k.ring("matt",Vector3(0.135,0.024,0.044),Vector3.UP,0.039,0.0017,Color(0.49,0.22,0.09),44)
	k.rod("matt",Vector3(0.24,0.014,-0.155),Vector3(0.305,0.010,0.106),0.006,Color(0.49,0.21,0.035))
	k.rod("matt",Vector3(0.305,0.010,0.106),Vector3(0.31,0.007,0.123),0.0037,Color(0.75,0.57,0.26))
	k.rod("matt",Vector3(0.31,0.007,0.123),Vector3(0.312,0.005,0.128),0.002,Color("1c1d26"))
	written = k.hang(self,"OurAccount")
	written.position = ledger.position
	written.rotation_degrees.y = -6
	for label: Array in [["Lahore",-0.105,-0.188],["Amritsar",0.123,-0.188],["Kiran Kaur",0.123,-0.122],[Punjabi.IN_BOOK[entry][0],0.123,-0.038]]:
		if label[0]=="":
			continue
		var words := Rail.letters(label[0],0.022 if label[2]!=-0.038 else 0.031,Color("222736"))
		written.add_child(words)
		words.rotation_degrees.x = -90
		words.position = Vector3(label[1],0.025,label[2])


func _people() -> void:
	var k := Craft.new(252)
	var queue := []
	for group: Vector3 in [Vector3(-13.6,0,4),Vector3(-7,0,9.6),Vector3(9.87,0,5.37),
			Vector3(9.53,0,-4.18),Vector3(-13,0,-2.86), Vector3(-7,0,-15.46)]:
		for i in 5:
			var rad := TAU*i/5.0 + 0.34
			var outfit: String = ["reader","aunt","girl_up","elder_up","mother"][(i+k.rng.randi()%3)%5]
			var shift := Vector3(cos(rad)*1.2,0,sin(rad)*1.2)
			var dye := Color(k.rng.randf_range(-0.19,0.08),k.rng.randf_range(-0.21,0.10),k.rng.randf_range(-0.19,0.08))
			queue.append([outfit,group+shift,rad_to_deg(atan2(-shift.x,-shift.z)),dye])
		k.set_at(Craft.place(group.x,0,group.z,Vector3(0,k.rng.randi_range(-63,63),0)),func() -> void:
			Things.folded(k,[HONEY,MOSS,BLUE],Vector2(0.63,0.57)))
	k.hang(self,"WaitingBundles")
	Crowd.gather(self,"OtherJourneys",queue,65.0)


func reflect(j: Journey, snap := false) -> void:
	if j.reached("tap") and j.paper.taken>=.0 and bookmark==null:
		bookmark = Footbridge.Door.sheet(self,j.paper.taken)
		bookmark.position = COUNTER+Vector3(-.239,.726,.156)
		bookmark.rotation_degrees = Vector3(-90.,-14.,.0)
	if j.reached("leave"):
		_opened_book(j.entry)
		if bookmark!=null:
			bookmark.position = ledger.position+Vector3(-.116,.028,-.048)
			bookmark.rotation_degrees = Vector3(-90.,6.,.0)
	name_line.text = ON_BOARD[j.board]
	blue_line.text = "Sakina    /    Blue courtyard" if j.address else ("The blue quilt is finished" if j.message == "stitch" else "")
	runner_copy.visible = j.copied == ""
	cup.visible = j.step != "cup" and not j.reached("home")
	cup.position = PUMP+Vector3(-0.46,0.195,0.22) if j.step == "pump" else Vector3(-5.3,0.018,-0.87)
	if j.reached("tap") and j.hem!=_made_stitches:
		_made_stitches = j.hem
		if sampler!=null:
			sampler.queue_free()
		sampler = Workroom.square(self,j.hem,j.silk)
	if j.reached("tap") and service == null:
		service = TeaService.new()
		add_child(service)
		service.position = COUNTER+Vector3.UP*0.72
		service.build(cup_on_step)
	var side := j.by_washing()
	var front := j.reached("door") and not side
	var rear := (j.reached("door") and side) or Journey.Dyer.unbarred(j)
	var home := j.step=="home" or j.aunt_out()
	if j.step=="watch":
		front = false
		rear = false
	inner.swing(0,-2,-1,home)
	for pair: Array in [[gate,_street_gate,front],[back,_rear_gate,rear],[door,_home_gate,home]]:
		var body: StaticBody3D = pair[1]
		var hinge: Node3D = pair[0]
		var open: bool = pair[2]
		var angle := (PI*0.41 if hinge is LaneBar else PI*0.49) if open else 0.0
		var axis := ^"lift" if hinge is LaneBar else ^"rotation:y"
		body.collision_layer = 0 if open else Solid.Layer.WORLD
		if snap:
			hinge.set_indexed(axis,angle)
		elif not is_equal_approx(hinge.get_indexed(axis),angle):
			hinge.create_tween().tween_property(hinge,axis,angle,0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	advance(j)


func advance(j: Journey) -> void:
	clock_hand.rotation.z = -TAU*(j.elapsed/600.0)
	if train != null and train.visible:
		outer.clear_line(j.elapsed-Journey.TRAIN_MOVES)
		var seconds := maxf(j.elapsed-Journey.TRAIN_MOVES,0.0)
		train.stand_at(Train.LEAVES + seconds/Train.SECONDS)


func moonlit(j: Journey) -> void:
	door.rotation.y = j.watch.hinge()
	_home_gate.collision_layer = 0 if door.rotation.y>=1.18 else Solid.Layer.WORLD
	var last: float = j.watch.beats.back() if not j.watch.beats.is_empty() else -5.0
	inner.swing(j.watch.seconds,last,j.watch.seconds-j.watch.unfasten())


func close_yard() -> void:
	inner.clear_lights()
	inner.swing(0,-2,-1)
	door.rotation.y = 0.0
	_home_gate.collision_layer = Solid.Layer.WORLD
