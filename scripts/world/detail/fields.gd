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
	return absf(from_road) <= 3.04 or (p.x < 38.0 and absf(from_road) < 6) or (p.x > 170 and p.x < 215 and from_road > -5.4 and from_road < 9.0) or (p.x > 110 and p.x < 136 and from_road < 0.0 and from_road > -15) or (p.x > 274 and p.x < 314 and from_road > -12 and from_road < 1.0) or (p.x > 353 and absf(from_road) < 6.4)


static func soil(p: Vector2) -> Array:
	var side := p.y - lane(p.x)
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
	if p.y < 52 and not bare(p,side):
		top += 0.046 + 0.04*r
		wet += 0.16
	elif near < 3.3:
		var rut := exp(-pow((near - 0.748 + 0.082*r)/0.208,2))
		top -= 0.032 * rut
		wet += 0.15 * rut
	elif p.y > 65.0:
		top += 0.28*r
	return [top+0.018*r,Color(wet,worn,0.44*dry,1)]


static func ground(parent: Node3D) -> void:
	# Enough mesh density for wheel ruts without making distant fields costly.
	for pair: Array in [[25,105],[105,171],[171,229],[229,247],[247,322],[322,396]]:
		var x: float = pair[0]
		var size: float = pair[1]-x
		var z := -47.0 if x < 150 else 3.0
		var step := 0.53 if x < 229 or x >= 247 else 0.28
		Ground.stretch(parent,"WheelTracks",Rect2(x,z,size,66-z),step,soil)
		Ground.stretch(parent,"FarSoil",Rect2(x,-132.0,size,z+132),1.75,soil)
		Ground.stretch(parent,"FarSoil",Rect2(x,66,size,105),1.6,soil)
	var water := Ground.stretch(parent,"Canal",Rect2(CANAL-6.25,-130,12.5,300),0.65,func(_p: Vector2) -> Array: return [-0.96,Color.WHITE])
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


static func rails(parent: Node3D, start: float, finish := 334) -> void:
	var k := Craft.new(3654)
	k.steady = true
	for i in range(int(start),finish,10):
		var end := minf(i+10,finish)
		var slope := rad_to_deg(atan((Road.grade(end)-Road.grade(i))/(end-i)))
		for z: float in [54.50,60.2]:
			k.set_at(Craft.place(i,Road.grade(i)-0.116,z,Vector3(0,0,slope)),func() -> void: Rail.track(k,0,end-i))
	k.hang(parent,"LineEast",126.0,false)


## Narrow triangles in bunches, swept by a common wind. The blades get
## shorter on the bund. The footpaths remain bare from ground to sky.
static func crops(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 27857
	var grass := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var ink := PackedColorArray()
	var uv := PackedVector2Array()
	for j in 10:
		var angle := j * 2.404
		var lean := Vector3(cos(angle),0,sin(angle))
		var across := Vector3(lean.z,0,-lean.x)
		var tall := rng.randf_range(0.35,0.83)
		var root := lean*rng.randf_range(0.0,0.26) - Vector3.UP*0.075
		var tip := root+Vector3.UP*tall+lean*rng.randf_range(0.08,0.21)
		var half := root.lerp(tip,0.55)+Vector3.UP*0.08
		var hue := Color(rng.randf_range(0.76,1.08),rng.randf_range(0.91,1.12),0.78)
		for p in [root-across*0.027,root+across*0.027,half+across*0.027,half+across*0.027,root-across*0.027,half-across*0.027,half-across*0.027,half+across*0.027,tip]:
			points.append(p)
			ink.append(hue)
			uv.append(Vector2(0.0,clampf(p.y/tall,0.0,1.0)))
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_COLOR] = ink
	a[Mesh.ARRAY_TEX_UV] = uv
	grass.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat := ShaderMaterial.new()
	mat.shader = Paddy
	grass.surface_set_material(0,mat)
	for start in range(36,396,20):
		var plants: Array[Transform3D] = []
		var strip := rng.randf_range(0.56,1.1)
		for i in 35:
			var x := start+i * 0.571
			var z0 := lane(x)
			if absf(x-CANAL) < 6.6:
				continue
			for j in 230:
				var z := z0-29+j*0.657
				if z > 88:
					break
				var from_road := z-z0
				if bare(Vector2(x,z),from_road) or (z>=51 and z<63.0) or fmod(z+60,18)<0.5:
					continue
				if (absf(from_road)>16.0 and absf(z-58)>14.0 and rng.randf() < 0.79) or rng.randf()<0.075:
					continue
				var scale_up := smoothstep(3,4.8,absf(from_road)) * strip
				var tall := rng.randf_range(0.58,1.09) * (0.22 + scale_up)
				var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.47,tall,1.42))
				var y := 0.0 if z<49 else Road.grade(x)-0.12
				plants.append(Transform3D(b,Vector3(x+rng.randf_range(-0.23,0.23),y,z+rng.randf_range(-0.19,0.19))))
		if plants.is_empty():
			continue
		var patch := MultiMesh.new()
		patch.transform_format = MultiMesh.TRANSFORM_3D
		patch.mesh = grass
		patch.instance_count = plants.size()
		for i in plants.size():
			patch.set_instance_transform(i,plants[i])
		var part := MultiMeshInstance3D.new()
		part.name = "StandingCrop"
		part.multimesh = patch
		part.visibility_range_end = 61.0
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
			trees.append(Craft.place(t.x,t.y,t.z,Vector3(0,rng.randi()%360,0),rng.randf_range(0.75,1.18)))
			Solid.post(parent,t,0.23,3.6)
		for j in 20:
			var x := 36 + i * 70 + rng.randf_range(0,71)
			if absf(x-CANAL)<8:
				continue
			var z := lane(x)-rng.randf_range(22.0,57.0) if j%2==0 else rng.randf_range(71.0,100.0)
			far.append(Craft.place(x,-0.3+Road.grade(x)*float(z>54),z,Vector3(0,j*68,0),rng.randf_range(0.58,1.39)))
		if not trees.is_empty():
			var close := Factory.create_grove({"tall":9.2,"spread":4.35,"seed":128+i},trees)
			parent.add_child(close)
		var background := Factory.create_grove({"tall":11.6,"spread":5.1,"seed":372+i},far)
		parent.add_child(background)
		for piece: GeometryInstance3D in background.find_children("*","GeometryInstance3D",true,false):
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.visibility_range_end = 180
