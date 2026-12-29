extends RefCounted
## Fields alongside the canal and the cart road. The railway keeps level
## through the bridge. From there it goes down into the Amritsar cutting.
const Ground := preload("res://scripts/world/detail/ground.gd")
const Road := preload("res://scripts/story/passage_time.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Rail := preload("res://scripts/world/rail/station_shapes.gd")
const Paddy := preload("res://shaders/paddy.gdshader")
const Water := preload("res://shaders/irrigation.gdshader")

const ROUTE: Array[Vector2] = [
	Vector2(20.0,-18.5),Vector2(44,-18.5),Vector2(77,-5),Vector2(104,14),
	Vector2(137,34.5),Vector2(168,44.5),Vector2(200,44.5),Vector2(221,39.5),
	Vector2(254,39.5),Vector2(287,27.0),Vector2(320,31.0),Vector2(357,42.0),
	Vector2(390,47.0),Vector2(414,47.0)]
const OPEN := 52.0
const CANAL := 238.0
const FRINGE := Color(0.16,0.21,0.055)
const EARTH := Color(0.33,0.21,0.101)

static func lane(x: float) -> float:
	for i in range(1, ROUTE.size()):
		var a := ROUTE[i-1]
		var b := ROUTE[i]
		if x <= b.x:
			return lerpf(a.y,b.y,clampf((x-a.x)/(b.x-a.x),0,1))
	return ROUTE[-1].y


static func path(x: float, side := 0.0) -> Vector3:
	return Vector3(x,-0.10+0.10*smoothstep(29,41,x),lane(x)+side)


static func bare(p: Vector2, from_road: float) -> bool:
	return (p.x>243 and p.x<252.3 and p.y>23.3 and p.y<30.7) or absf(from_road) <= 3.04 or (p.x < 38.0 and absf(from_road) < 6) or (p.x > 170 and p.x < 215 and from_road > -5.4 and from_road < 9.0) or (p.x > 110 and p.x < 136 and from_road < 0.0 and from_road > -15) or (p.x > 274 and p.x < 314 and from_road > -12 and from_road < 1.0) or (p.x > 353 and absf(from_road) < 6.4)


static func soil(p: Vector2, centre := INF) -> Array:
	var side := p.y - (lane(p.x) if centre==INF else centre)
	var near := absf(side)
	var wet := 0.09 + 0.08*sin(p.x*0.8+p.y*0.7)
	var dry := smoothstep(0.88,3.18,near)
	var worn := 1.0 - dry
	var top := -0.02 + 0.1*(smoothstep(28,40,p.x)-1.0)
	var cut := smoothstep(48.6,53.0,p.y)
	top += (Road.grade(p.x)-0.12)*cut
	if absf(p.x-CANAL) < 7.25:
		top -= 2.8*(1.0-smoothstep(4.68,7.25,absf(p.x-CANAL)))
		wet += 0.35
	var r := sin(p.x*0.49+p.y*0.38) * sin(p.x*0.26-p.y*0.29)
	var field := not bare(p,side)
	if p.y < 52 and field:
		top += 0.046 + 0.04*r
		wet += 0.16
	elif near < 3.3:
		var rut := exp(-pow((near - 0.748 + 0.082*r)/0.208,2))
		top -= 0.032 * rut
		wet += 0.15 * rut
	elif p.y > 65.0:
		top += 0.28*r
	# A fourth channel reserves standing crops for the farm ground.
	var cover := 1.0
	if field and (p.y<51.0 or p.y>=63.0):
		cover -= smoothstep(6.35,7.44,absf(p.x-CANAL)) * smoothstep(0.12,1.45,fposmod(p.y+60.0,18.0))
	return [top+0.018*r,Color(wet,worn,0.44*dry,cover)]


## All sections share a cross-section. Most points sit at the wheel
## ruts, the verge and the railway cutting. Ground at the horizon needs
## only a few. Neighbouring sections join vertex for vertex.
const STRIPS := [25,45,65,85,105,125,145,165,185,205,229,238,247,267,287,307,327,347,367,382,396]
const RUTS := [-10.0,-7.6,-6.3,-5.3,-4.4,-3.8,-3.2,-2.9,-2.4,-1.9,-1.46,-1.1,-0.94,-0.75,-0.59,-0.38,0.0,
	0.38,0.59,0.75,0.94,1.1,1.46,1.9,2.4,2.9,3.2,3.8]

static func field_strip(parent: Node3D, strip: int) -> void:
	var west: float = STRIPS[strip]
	var east: float = STRIPS[strip+1]
	var step := 0.54 if west < 229 or west >= 247 else 0.25
	var across := ceili((east-west)/step)
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var faces := PackedInt32Array()
	for i in across+1:
		var x := lerpf(west,east,float(i)/across)
		var centre := lane(x)
		var rows := PackedFloat32Array()
		for n in 13:
			rows.append(lerpf(-132.0,centre-10.0,n/13.0))
		for side: float in RUTS:
			rows.append(centre+side)
		for n in range(1,11):
			rows.append(lerpf(centre+3.8,51.0,n/10.0))
		rows.append_array([52,53,55,58,61,64,68,73,79,88,103,127,170])
		for j in rows.size():
			var z := rows[j]
			var at := points.size()
			var state := soil(Vector2(x,z),centre)
			points.append(Vector3(x,state[0],z))
			colors.append(state[1])
			if i<across and j+1<rows.size():
				var next := at+rows.size()
				faces.append_array([at,next,next+1,at,next+1,at+1])
	Ground._sheet(parent,"WheelTracks",points,colors,faces,"open_ground")


static func ground(parent: Node3D) -> void:
	for i in STRIPS.size()-1:
		field_strip(parent,i)
	banks(parent)


static func banks(parent: Node3D) -> void:
	var water := Ground.stretch(parent,"Canal",Rect2(CANAL-6.25,-130,12.5,300),0.83,func(_p: Vector2) -> Array: return [-0.96,Color.WHITE])
	var mat := ShaderMaterial.new()
	mat.shader = Water
	water.get_child(0).material_override = mat
	water.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Solid.box(parent,Vector3(219,-0.31,8),Vector3(370,0.62,96))
	Solid.box(parent,Vector3(30,-0.43,-18.5),Vector3(12,0.68,14))
	# A small rise out of Lahore.
	var ramp := Solid.box(parent,Vector3(35,-0.30,-18.5),Vector3(6,0.50,14))
	ramp.rotation.z = 0.032
	for i in range(1,ROUTE.size()):
		var a := ROUTE[i-1]
		var b := ROUTE[i]
		for s: float in [-1.0,1.0]:
			var wa := _width(a.x, a.y, s)
			var wb := _width(b.x, b.y, s)
			_edge(parent,a+Vector2(0,wa),b+Vector2(0,wb))
	_edge(parent,Vector2(20,-25),Vector2(20,-12))
	_edge(parent,Vector2(403.5,21.0),Vector2(403.5,44.0))
	_edge(parent,Vector2(403.5,50.0),Vector2(403.5,54.0))
	# There is one road bridge. The low brick curb follows the canal.
	for x: float in [231.9,244.1]:
		for z: float in [22.0,57.0]:
			Solid.box(parent,Vector3(x,1.0,z),Vector3(0.31,3,29.5),0.0,Solid.Layer.EDGE)


static func _edge(parent: Node3D, a: Vector2, b: Vector2) -> void:
	var span := b-a
	var center := (a+b)*0.5
	Solid.box(parent,Vector3(center.x,0.96,center.y),Vector3(span.length()+0.34,3.2,0.34),-span.angle(),Solid.Layer.EDGE)


static func _width(x: float, z: float, s: float) -> float:
	var amount := 6 if x < 46 or x > 378 else 14
	if s < 0.0:
		return -amount
	return minf(amount,51.5-z)


static func rails(parent: Node3D, start: float, finish := Road.RAIL_END) -> void:
	var k := Craft.new(3654)
	k.steady = true
	for i in range(int(start),finish,10):
		var end := minf(i+10,finish)
		var slope := rad_to_deg(atan((Road.grade(end)-Road.grade(i))/(end-i)))
		for z: float in Road.Train.BOTH_TRACKS:
			k.set_at(Craft.place(i,Road.grade(i)+Road.Train.RAIL-Rail.TOP,z,Vector3(0,0,slope)),func() -> void: Rail.track(k,0,end-i))
	k.hang(parent,"LineEast",126.0,false)


## A handful of bent blades. The clump shares an index buffer in each
## field. The last section curls over, catching the light above the bund.
static func _seedlings(rng: RandomNumberGenerator) -> ArrayMesh:
	var grass := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var ink := PackedColorArray()
	var uv := PackedVector2Array()
	var faces := PackedInt32Array()
	for j in 11:
		var angle := j * 2.404
		var lean := Vector3(cos(angle),0,sin(angle))
		var across := Vector3(lean.z,0,-lean.x)
		var tall := rng.randf_range(0.43,0.89)
		var root := lean*rng.randf_range(0.0,0.22) - Vector3.UP*0.09
		var tip := root+Vector3.UP*tall+lean*rng.randf_range(0.13,0.32)
		var half := root.lerp(tip,0.36)+Vector3.UP*0.21
		var end := root.lerp(tip,0.76)+Vector3.UP*0.147
		var hue := Color(rng.randf_range(0.78,1.14),rng.randf_range(0.91,1.11),rng.randf_range(0.84,1.06))
		var index := points.size()
		var width := rng.randf_range(0.014,0.024)
		points.append_array([root-across*width,root+across*width,half-across*width,half+across*width,end-across*width*0.57,end+across*width*0.57,tip])
		for u: float in [0.0,0.0,0.48,0.48,0.82,0.82,1.0]:
			ink.append(hue)
			uv.append(Vector2(float(uv.size()%2),u))
		for n: int in [0,1,2,1,3,2,2,3,4,3,5,4,4,5,6]:
			faces.append(n+index)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = ink
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = faces
	grass.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := ShaderMaterial.new()
	mat.shader = Paddy
	grass.surface_set_material(0,mat)
	return grass


## Small spatial batches. Looking at a face from the road should not also
## draw the field across the rails, or all the plants behind the camera.
static func crops(parent: Node3D, first := 36, finish := 396) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 27857
	var grass := _seedlings(rng)
	for start in range(first,finish,12):
		rng.seed = 27857 + start
		var cells := {}
		var strip := 0.87 + 0.16*sin(start*0.087)
		for i in 24:
			var x := start+i * 0.5
			var z0 := lane(x)
			if absf(x-CANAL) < 6.6:
				continue
			for j in 174:
				var z := z0-22+j*0.522
				if z > 78.5:
					break
				var from_road := z-z0
				if bare(Vector2(x,z),from_road) or (z>=51 and z<63.0) or fposmod(z+60.0,18.0)<0.5:
					continue
				if (absf(from_road)>13.0 and absf(z-58)>15.0) or rng.randf()<0.047:
					continue
				var scale_up := smoothstep(3,4.8,absf(from_road)) * strip
				var tall := rng.randf_range(0.71,1.14) * (0.26 + scale_up)
				var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.17,tall,1.14))
				var y := 0.0 if z<49 else Road.grade(x)-0.12
				var cell := floori(z/12)
				if not cells.has(cell):
					cells[cell] = []
				cells[cell].append(Transform3D(b,Vector3(x+rng.randf_range(-0.135,0.135),y,z+rng.randf_range(-0.145,0.145))))
		for plants: Array in cells.values():
			var patch := MultiMesh.new()
			patch.transform_format = MultiMesh.TRANSFORM_3D
			patch.mesh = grass
			patch.instance_count = plants.size()
			for i in plants.size():
				patch.set_instance_transform(i,plants[i])
			var part := MultiMeshInstance3D.new()
			part.name = "StandingCrop"
			part.multimesh = patch
			part.visibility_range_end = 35.0
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(part)


static func groves(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 18874
	for i in 5:
		var trees: Array[Transform3D] = []
		var far: Array[Transform3D] = []
		for j in 9:
			var x := 42.0 + i*70.0 + j*7.8 + rng.randf_range(-3.0,3.0)
			if absf(x-CANAL)<10 or absf(x-196)<14:
				continue
			var side := (-1 if j%3==0 or x>150 else 1)*rng.randf_range(4.6,9.5)
			if x>110 and x<134 and side<0:
				continue
			var t := path(x,side)
			var at := Craft.place(t.x,t.y,t.z,Vector3(0,rng.randi()%360,0),rng.randf_range(0.75,1.18))
			# Keep the same roots and passage width. Each crown has grown
			# towards a different patch of light, with gaps over the road.
			var stretch := sin(x * 5.83)
			at.basis = at.basis.scaled_local(Vector3(1.0 + stretch*0.23, 0.91 + 0.19*cos(x), 1.01 - stretch*0.18))
			at.basis.y.x += 0.063 * cos(x*0.88)
			at.basis.y.z += 0.057 * stretch
			trees.append(at)
			Solid.post(parent,t,0.23,3.6)
		for j in 20:
			var x := 36 + i * 70 + rng.randf_range(0,71)
			if absf(x-CANAL)<8:
				continue
			var z := lane(x)-rng.randf_range(22.0,57.0) if j%2==0 else rng.randf_range(71.0,100.0)
			far.append(Craft.place(x,-0.3+Road.grade(x)*float(z>54),z,Vector3(0,j*68,0),rng.randf_range(0.58,1.39)))
		if not trees.is_empty():
			for m in 2:
				var row: Array[Transform3D] = trees.slice(m,trees.size(),2)
				if row.is_empty():
					continue
				var close := Factory.create_grove({
					"habit":"wide" if m else "tall","tall":7.5 if m else 10.2,
					"spread":4.1 if m else 2.74,"seed":128+i+m*11,
					"clumps":24,"sprays":58 if m else 45,"spray_size":0.88,
					"hue":Color(0.82,0.93,0.99) if m else Color(0.53,0.93,1.28)},row)
				parent.add_child(close)
				for piece: GeometryInstance3D in close.get_children():
					piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					piece.visibility_range_end = 142
		var background := Factory.create_grove({
			"habit":"wide" if i%2 else "tall","tall":10.7,"spread":4.6,"seed":372+i,
			"sprays":22,"spray_size":1.53,"clumps":16,"hue":Color(0.44,0.87,1.23)},far)
		parent.add_child(background)
		for piece: GeometryInstance3D in background.find_children("*","GeometryInstance3D",true,false):
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.visibility_range_end = 180
