extends RefCounted
## The railway and the road use the same ground. Distances and daylight
## are compressed. Only play advances this clock. The time of a walk is
## never inferred from how far Kiran has managed to get.
const Train := preload("res://scripts/world/rail/train.gd")
const Shapes := preload("res://scripts/world/rail/train_shapes.gd")

const HALT_X := 194.0
const CITY := 420.0
const CITY_Z := Train.TRACK - 14.30
const CITY_GRADE := 1.06
const STOP := HALT_X - (Train.FRONT - 15.35 - Shapes.PITCH * (Train.OURS + 0.5) + 4.4)
const START_BRAKING := Train.FASTEST / Train.PULLS
const AT_HALT := STOP * 2.0 / Train.FASTEST
const LEAVE_HALT := AT_HALT + 33.0
const RUN_ON := (CITY - HALT_X) * 2.0 / Train.FASTEST
const END := LEAVE_HALT + RUN_ON
const CART_LEAVES := 124.0
const ARRIVE_WALKING := 228.0

var time := 0.0
var apart := false
var offer := ""
var scrap := ""
var seen: Array[String] = []
var where: Array = []


func advance(delta: float) -> void:
	time = clampf(time + maxf(delta, 0.0), 0.0, 3600.0)


## Constant acceleration to running speed. The halt and the final stop
## both have continuous velocity, including across a save/reload.
func locomotive() -> Vector2:
	if time < START_BRAKING:
		return Vector2(Train._way(time, Train.PULLS), time * Train.PULLS)
	if time < AT_HALT:
		var brake := Train.FASTEST / (AT_HALT - START_BRAKING)
		var left := AT_HALT - time
		return Vector2(STOP - 0.5 * brake * left * left, brake * left)
	if time < LEAVE_HALT:
		return Vector2(STOP, 0)
	var t := minf(time - LEAVE_HALT, RUN_ON)
	var half := RUN_ON * 0.5
	var a := Train.FASTEST / half
	if t < half:
		return Vector2(STOP + 0.5 * a * t * t, a * t)
	return Vector2(STOP + CITY - HALT_X - 0.5 * a * (RUN_ON - t) * (RUN_ON - t), a * (RUN_ON - t))


static func grade(x: float) -> float:
	return -CITY_GRADE * smoothstep(252.0, 334.0, x)


func to_save() -> Dictionary:
	return {"apart":apart,"time":time, "offer":offer, "scrap":scrap, "seen":seen.duplicate(), "where":where.duplicate()}


static func _number(n: Variant) -> bool:
	return (n is float or n is int) and is_finite(n)


func restore(d: Variant, rail: bool) -> void:
	if not d is Dictionary:
		return
	apart = is_same(d.get("apart"),true)
	if _number(d.get("time")):
		time = clampf(d.time, 0, 3600)
	if d.get("offer") in ["invited","known","called","private","declined"]:
		offer = d.offer
	if offer != "" and offer != "declined" and d.get("scrap") in ["kept","given"]:
		scrap = d.scrap
	seen.clear()
	if d.get("seen") is Array:
		for id: Variant in d.seen:
			if id in ["start","bell","waiting","left","wheel","word","orchard","arrived","child","seam","water","sun","bar","canal"] and not id in seen:
				seen.append(id)
	where = []
	var pt: Variant = d.get("where")
	if pt is Array and pt.size() == 4 and pt.all(_number):
		if rail and pt[0] > -25 and pt[0] < -10 and absf(pt[1]) <= 1.4:
			where = pt.duplicate()
		elif not rail and pt[0] >= 16 and pt[0] < 409 and pt[1] > -30 and pt[1] < 52:
			where = pt.duplicate()
