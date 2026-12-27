extends RefCounted
## A low leather shoe with a closed toe, folded rim and two layers
## of sole. Paired in one mesh. The two lasts are measured in the
## model's own coordinates, so Stride can move skin and leather together.
const Kit := preload("res://scripts/core/mesh_kit.gd")
const Stride := preload("res://scripts/world/stride.gd")
const Folk := preload("res://shaders/folk.gdshader")

# Left and right centre (x, z), turn in degrees, length, width.
const LAST := {
	"father":[Vector3(-0.1268,0.0464,-14.76),Vector3(0.1978,0.166,12.85),0.261,0.097],
	"elder_up":[Vector3(-0.1411,0.0415,-11.33),Vector3(0.1411,0.1216,11.3),0.259,0.098],
	"elder":[Vector3(-0.1961,0.4529,-9.54),Vector3(0.1962,0.5529,9.4),0.259,0.098],
	"girl_up":[Vector3(-0.0807,0.0681,-6.56),Vector3(0.0767,0.0432,6.56),0.154,0.063],
	"mother":[Vector3(-0.1336,0.1262,-6.12),Vector3(0.103,0.0663,6.9),0.217,0.089],
	"keeper":[Vector3(-0.1565,0.0976,-12.49),Vector3(0.1566,0.0475,12.34),0.259,0.097],
	"aunt":[Vector3(-0.1129,0.0655,-12.94),Vector3(0.1075,0.1156,13.53),0.211,0.086],
	"reader":[Vector3(-0.1251,0.0689,-11.88),Vector3(0.1404,0.1289,11.36),0.258,0.096],
	"lampman":[Vector3(-0.1436,0.1384,-11.0),Vector3(0.128,0.0684,11.8),0.262,0.097],
	"carter":[Vector3(-0.2224,0.5272,-15.33),Vector3(0.2226,0.407,14.92),0.260,0.095]
}
# Lengthwise fraction, relative width. First and last close the ends.
const CUT := [
	[-0.053,0.018],[-0.046,0.362],[-0.021,0.571],[0,0.66],[0.047,0.73],
	[0.12,0.77],[0.235,0.792],[0.323,0.801],[0.462,0.932],[0.53,0.974],
	[0.604,1.0],[0.72,1.0],[0.80,0.989],[0.868,0.951],[0.934,0.88],
	[0.972,0.80],[1.014,0.665],[1.047,0.486],[1.081,0.27],[1.108,0.095],[1.12,0.015]
]
const TONES := {
	"girl_up":Color("783d31"), "keeper":Color("84462b"), "mother":Color("824438"),
	"father":Color("653627"), "aunt":Color("5b3126"), "reader":Color("432624"),
	"elder":Color("875538"), "elder_up":Color("875538")
}
static var cache := {}


static func pair(figure: String, height: float) -> MeshInstance3D:
	if not LAST.has(figure):
		return null
	if not cache.has(figure):
		var kit := Kit.new()
		var shoe: Array = LAST[figure]
		for i in 2:
			_make(kit,shoe[i],shoe[2],shoe[3],1.0 if i>0 else -1.0,TONES.get(figure,Color("6a412d")))
		var mesh: ArrayMesh = kit.meshes().hide
		var m := ShaderMaterial.new()
		m.shader = Folk
		m.set_shader_parameter("neck",Vector3(0,height,0))
		m.set_shader_parameter("ankles",Stride.ANKLES.get(figure,Vector2.ZERO))
		m.set_shader_parameter("drape",5)
		m.set_shader_parameter("roughness",0.64)
		m.set_shader_parameter("shine",0.31)
		m.set_shader_parameter("dust",0.12)
		mesh.surface_set_material(0,m)
		cache[figure] = mesh
	var out := MeshInstance3D.new()
	out.name = "Shoes"
	out.mesh = cache[figure]
	out.extra_cull_margin = 0.60
	return out


static func _make(kit: Kit, fit: Vector3, length: float, width: float, sign_x: float, hide: Color) -> void:
	var sole := []
	var side := [[],[]]
	var band := [[],[]]
	var top := []
	var rim := [[],[]]
	var ends := [[],[]]
	var edge := []
	var transform := Transform3D(Basis(Vector3.UP,deg_to_rad(fit.z)),Vector3(fit.x,0,fit.y))
	var scale := width/0.097
	for section: Array in CUT:
		var u: float = section[0]
		var wide: float = (width*0.5+0.008*scale)*section[1]
		var bottom := -0.0024*scale+scale*0.169*pow(maxf(u-0.84,0.0),2)
		var at := transform.translated_local(Vector3(-sign_x*scale*0.005*(1.0-smoothstep(0.19,0.55,u)),bottom,(u-0.5)*length))
		var high := scale*(0.058-0.018*smoothstep(0.03,0.31,u)-0.022*smoothstep(0.54,1.15,u))
		var turn := 0.012*scale*smoothstep(0.95,1.11,u)
		var line := []
		for i in 2:
			var x := -wide if i==0 else wide
			var foot := at*Vector3(x,0,0)
			var seam := at*Vector3(x*1.022,0.011*scale,0)
			var centre := at*Vector3(x,0.026*scale+turn*0.5,0)
			var lip := at*Vector3(x*0.958,high+turn,0)
			line.append(foot)
			if section==CUT.front():
				ends[0].append([lip,centre,seam,foot])
			elif section==CUT.back():
				ends[1].append([foot,seam,centre,lip])
			band[i].append([foot,seam] if i==0 else [seam,foot])
			side[i].append([seam,centre,lip] if i==0 else [lip,centre,seam])
			if u<=0.53:
				rim[i].append(lip)
		sole.append([line[1],line[0]])
		if u>=0.53:
			var row := []
			var rise := scale*(0.045-0.027*smoothstep(0.53,0.947,u)-0.018*smoothstep(0.973,1.118,u))
			for i in 13:
				var angle := PI*i/12.0
				row.append(at*Vector3(-cos(angle)*wide*0.958,high+turn+rise*pow(maxf(0.0,sin(angle)),0.74),0.0))
			top.append(row)
			edge.append(row[6])
	kit.sheet("hide",sole,Color("38241c"))
	var accent := hide.lerp(Color("daab65"),0.53)
	for i in 2:
		kit.sheet("hide",ends[i],hide)
		kit.sheet("hide",band[i],Color("74462a"))
		kit.sheet("hide",side[i],hide*0.91)
		_trim(kit,rim[i],0.0019*scale,accent)
	kit.sheet("hide",top,hide)
	_trim(kit,top[0],0.0024*scale,accent)
	_trim(kit,edge,0.0016*scale,hide.lerp(accent,0.47))


static func _trim(kit: Kit, edge: Array, size: float, cord: Color) -> void:
	var radii := []
	radii.resize(edge.size())
	radii.fill(size)
	kit.pole("hide",edge,radii,5,cord)
