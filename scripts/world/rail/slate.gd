extends RefCounted
## One clerk's hand. The letters are strokes made with the side of the
## chalk, in a 14 by 22 box. They are rasterised once into the slate's
## own surface. Red is fresh chalk, green is what survived the sleeve.
const Ink := preload("res://scripts/world/rail/slate.gdshader")
const Grain := preload("res://assets/textures/materials/noise.png")
const SIZE := Vector2(2.30, 1.36)
const HAND := {
	"A": "M0 22 L7 0 Q8 2 14 22 M3 15 L12 14",
	"D": "M1 1 L1 22 M0 1 C19 -2 19 22 1 22",
	"E": "M13 0 L1 1 L0 22 L14 21 M1 11 L11 10",
	"G": "M14 5 C9 -4 0 0 0 12 S13 26 14 15 L14 12 L8 12",
	"I": "M3 0 L11 0 M7 1 L6 22 M2 22 L11 22",
	"K": "M1 1 L1 22 M14 0 L2 13 M7 8 L14 22",
	"L": "M1 0 L0 22 L13 21",
	"M": "M0 22 L1 0 L7 12 L14 0 L14 22",
	"N": "M1 22 L1 0 Q5 6 14 22 L14 0",
	"O": "M8 0 C-1 -1 -4 21 6 22 C16 23 17 0 8 0",
	"P": "M1 1 L1 22 M0 1 Q15 -2 14 6 Q14 12 2 12",
	"R": "M1 22 L1 1 C18 -3 18 12 1 12 M6 12 L14 22",
	"S": "M14 4 C8 -4 0 1 1 6 C2 11 15 10 14 17 C12 24 3 23 0 19",
	"T": "M0 1 L14 0 M7 1 L6 22",
	"U": "M0 0 L0 14 C0 26 15 25 14 13 L14 0",
	"W": "M0 0 L3 22 L7 10 L11 22 L15 0",
	"Y": "M0 1 L7 12 L14 0 M7 12 L7 22",
	"0": "M8 0 C-1 -1 -3 22 6 22 C15 22 17 1 8 0",
	"1": "M2 5 L8 0 L7 22 M2 22 L12 22",
	"2": "M0 6 C2 -4 16 -1 13 7 Q12 11 0 22 L14 21",
	"3": "M0 3 C10 -4 19 4 6 10 C21 10 12 28 0 20",
	"4": "M11 22 L12 0 Q5 9 0 15 L15 15",
	"5": "M14 0 L2 1 L1 10 C19 4 17 27 0 21",
	"8": "M8 10 C-5 5 4 -3 11 1 C17 5 11 9 7 11 C-6 16 2 24 10 22 C17 19 13 13 8 10",
	"9": "M13 7 C14 -4 0 -2 0 7 C1 18 14 13 13 5 Q15 16 4 22",
	".": "M6 21 L6.4 20.7",
}
const RUB := "9.20"

static var _paint: ShaderMaterial


static func writing(lines: Array) -> MeshInstance3D:
	if _paint == null:
		_paint = _make(lines)
	var face := MeshInstance3D.new()
	face.name = "Chalk"
	var surface := QuadMesh.new()
	surface.size = SIZE
	face.mesh = surface
	face.material_override = _paint
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return face


static func _make(lines: Array) -> ShaderMaterial:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13081947
	var picture := '<svg xmlns="http://www.w3.org/2000/svg" width="1380" height="816" viewBox="0 0 2300 1360">'
	picture += '<rect width="2300" height="1360" fill="#000000"/><g fill="none" stroke-linecap="round" stroke-linejoin="round">'
	# The clerk wrote the old number low, then moved the new one up to
	# find a piece of dry slate. The rub crosses the two lower loops.
	picture += _line(rng, RUB, 1480, 433, 625, 166, "#00ff00", 2.34, -2.8)
	picture += '<path stroke="#580000" stroke-width="5" d="M101 190 Q700 183 1396 185 L2201 178 M106 668 Q761 675 2199 650 M1338 666 L1343 1258"/>'
	picture += '<path stroke="#330000" stroke-width="4" d="M128 865 L2170 855 M128 1050 Q1297 1064 2171 1041 M113 1250 L2145 1236 M1338 211 L1337 453"/>'
	for row: Array in lines:
		picture += _line(rng, row[0], row[1], row[2], row[3], row[4], row[5], row[6], row[7])
	# Two almost parallel strokes left by a chipped corner of the chalk.
	picture += '<path stroke="#780000" stroke-width="5" d="M155 551 L723 545 Q972 548 1192 534 M180 566 Q325 554 711 555"/>'
	picture += '</g></svg>'
	var marks := Image.new()
	var loaded := marks.load_svg_from_string(picture)
	assert(loaded == OK, "cannot draw the station slate")
	marks.generate_mipmaps()
	var made := ShaderMaterial.new()
	made.shader = Ink
	made.set_shader_parameter("writing", ImageTexture.create_from_image(marks))
	made.set_shader_parameter("grain", Grain)
	return made


static func _line(rng: RandomNumberGenerator, words: String, x: float, y: float, wide: float, tall: float, chalk: String, pressure: float, slope: float) -> String:
	var total := -5.0
	for c in words:
		total += _advance(c)
	var sx := wide / total
	var sy := tall / 22.0
	var text := ""
	for c in words:
		if c != " ":
			var top := y + rng.randf_range(-0.025, 0.025) * tall
			var thick := (pressure if c != "." else 3.96) * rng.randf_range(0.94, 1.05)
			text += '<path transform="translate(%.2f %.2f) rotate(%.2f) scale(%.3f %.3f)" stroke="%s" stroke-width="%.2f" d="%s"/>' % [
				x, top, rng.randf_range(-1.7, 2.2), sx, sy, chalk, thick, HAND[c]]
		x += _advance(c) * sx
		y += slope
	return text


static func _advance(c: String) -> float:
	return 12.0 if c == " " or c == "." else (16.0 if c == "I" or c == "1" else 19.0)
