extends RefCounted
## The planted foot moves the same distance back as its owner moves
## forward. The other leg passes it with the knee bent. All calculations
## are in the original figure's metres, before its world scale.
const STANCE := 0.576
const ANKLES := {
	"mother": Vector2(0.061,0.008), "aunt": Vector2(0.005,0.055),
	"father": Vector2(-0.003,0.111), "elder_up": Vector2(-0.009,0.073),
	"girl_up": Vector2(0.033,0.009), "keeper": Vector2(0.049,-0.001),
	"lampman": Vector2(0.086,0.018), "reader": Vector2(0.018,0.079),
}
const STEP := {"elder_up":0.324,"father":0.381,"girl_up":0.396,"keeper":0.374}
const ANKLE_HEIGHT := 0.067
const HIP := 0.62
var span := 0.54
var length := 0.72
var stance := Vector2.ZERO
var toe := 0.176
var left := Vector4.ZERO
var right := Vector4.ZERO
var body := Vector4.ZERO
var staff := Vector2.ZERO


func fit(figure: String,height: float) -> void:
	span = height*float(STEP.get(figure,0.404))
	length = maxf(height*(HIP-ANKLE_HEIGHT),0.1)
	stance = ANKLES.get(figure,Vector2.ZERO)
	toe = 0.137*height


## u is the fraction of the gait cycle measured from heel strike.
## Heel rises while the toe is still in contact. Ease the advancing
## foot into the final few centimetres before it takes weight again.
func _foot(u: float,ankle: float) -> Vector3:
	var z := 2.0*span*(STANCE*0.5-u+smoothstep(STANCE,1.0,u))
	var curl := 0.36*smoothstep(0.501,0.644,u)*(1.0-smoothstep(0.644,0.812,u))
	var rise := sin(PI*clampf((u-STANCE)/(1.0-STANCE),0.0,1.0))
	var y := length*0.095*rise*rise+sin(curl)*toe
	return Vector3(z+0.036-ankle,y,curl)


func _reach(foot: Vector3) -> float:
	return sqrt(maxf(0.0,length*length-foot.x*foot.x))+foot.y-length


## Two links of equal length. Intersect the circles about hip and ankle,
## taking the solution with the knee in front.
func _shin(foot: Vector3,down: float) -> Vector4:
	var vertical := length+down-foot.y
	var d2 := vertical*vertical+foot.x*foot.x
	var reach := 0.5*sqrt(maxf(0.0,length*length/maxf(d2,0.001)-1.0))
	return Vector4(foot.x,foot.y,foot.x*0.5+vertical*reach,(down+foot.y)*0.5+foot.x*reach)


func pose(angle: float) -> void:
	var u := fposmod(angle/TAU,1.0)
	var other := fposmod(u+0.5,1.0)
	var a := _foot(u,stance.x)
	var b := _foot(other,stance.y)
	var down := minf(_reach(a),_reach(b))-0.0018*length
	left = _shin(a,down)
	right = _shin(b,down)
	body = Vector4(down,-0.031*length*sin(TAU*u),a.z,b.z)
	# The end of Grandfather's stick goes down with the far foot.
	staff = Vector2(b.x,b.y*0.69)
