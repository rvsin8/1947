extends RefCounted
## The ways a player can take through the story, walked by the robot. Each returns when the next part
## of the story has begun.

const Facts := preload("res://scripts/story/facts.gd")
const Robot := preload("res://tests/robot.gd")

const COVER := 0
const PLAY := 2

# Hiding places on 14 August, and the ways between them and Father.
const TO_DOORWAY: Array[Vector2] = [Vector2(0.6, 3.3), Vector2(-1.9, 3.35), Vector2(-3.4, 3.05), Vector2(-5.4, 3.0), Vector2(-5.9, 1.6), Vector2(-6.8, 1.0)]
const TO_SHUTTER: Array[Vector2] = [Vector2(0.6, 3.3), Vector2(-1.9, 3.35), Vector2(-3.4, 3.05), Vector2(-5.6, 3.0), Vector2(-6.4, 1.2), Vector2(-6.4, -9.0), Vector2(-5.2, -12.0), Vector2(-1.2, -12.6), Vector2(2.6, -13.5)]
const HOME_FROM_SHOP: Array[Vector2] = [Vector2(-1.2, -12.6), Vector2(-5.2, -12.0), Vector2(-6.4, -9.0), Vector2(-6.4, 1.2)]
const TO_FATHER_FROM_LANE: Array[Vector2] = [Vector2(-5.6, 3.05), Vector2(-3.4, 3.05), Vector2(-1.9, 3.35), Vector2(0.6, 3.2), Vector2(1.5, 1.7), Vector2(1.3, 0.7)]
const OUT_AND_WAIT: Array[Vector2] = [Vector2(0.6, 3.3), Vector2(-1.9, 3.35), Vector2(-3.4, 3.05), Vector2(-5.3, 3.0), Vector2(-5.6, 1.6)]
const BACK_IN_QUIETLY: Array[Vector2] = [Vector2(-5.3, 3.0), Vector2(-3.4, 3.05), Vector2(-1.9, 2.5), Vector2(-1.7, 1.75)]
const TO_FATHER_FROM_COURT: Array[Vector2] = [Vector2(-0.4, 1.78), Vector2(1.3, 1.5), Vector2(1.3, 0.7)]

var r: Robot
var main: Node


func _init(robot: Robot) -> void:
	r = robot
	main = robot.main


func beat(name: String, limit := 60.0) -> bool:
	return await r.until(func() -> bool: return main.story != null and main.story.beat == name, limit, "the part “%s”" % name)


## Listens with E held for some seconds, low down, looking at somebody.
func listen(to: String, seconds: float) -> void:
	r.press(KEY_CTRL)
	await r.rest(0.4)
	r.face(main.story.person(to).eyes())
	r.press(KEY_E)
	await r.rest(seconds)
	r.release(KEY_E)
	r.release(KEY_CTRL)
	await r.rest(0.4)


## Opens the handkerchief, ties one thing into a free corner, closes it.
func tie(id: String) -> void:
	await r.until(func() -> bool: return not main.story.speaking, 20.0, "a quiet moment for the handkerchief")
	await r.tap(KEY_TAB)
	if not await r.until(func() -> bool: return main.story.kerchief != null, 3.0, "the open handkerchief"):
		return
	await r.rest(0.2)
	main.story.kerchief._choose(id)
	await r.tap(KEY_R)
	await r.rest(0.2)
	if not main.story.knots.is_tied(id):
		r.trouble("“%s” would not be tied" % id)
	await r.tap(KEY_TAB)
	await r.rest(0.2)


## Shows Father a knot and waits for his answer.
func show(id: String) -> void:
	await r.use("show")
	if not await r.until(func() -> bool: return main.story.kerchief != null, 4.0, "the handkerchief held out to Father"):
		return
	await r.rest(0.2)
	main.story.kerchief._marks[main.story.knots.corner_of(id)].grab_focus()
	await r.rest(0.1)
	await r.tap(KEY_E)
	await r.rest(0.6)
	await r.until(func() -> bool: return not main.story.speaking, 60.0, "Father's answer")


# ---------------------------------------------------------------- July

## From the courtyard to Mother's handkerchief. With `curious` false the child hears nothing on purpose.
func whisper(curious := true) -> void:
	await r.until(func() -> bool: return main.hud.hint_text.contains("Ctrl"), 90.0, "the hint about going down low")
	r.press(KEY_CTRL)
	await beat("whisper")
	await r.go([Vector2(-0.1, 1.72), Vector2(-3.0, 1.72)])
	await r.until(func() -> bool: return not main.story.talks.is_empty(), 40.0, "the whisper at the door")
	if curious:
		r.face(main.story.person("mother").eyes())
		r.press(KEY_E)
	await beat("handkerchief", 180.0)
	r.release(KEY_E)
	r.release(KEY_CTRL)


func to_mother() -> void:
	await r.go([Vector2(0.05, 1.8), Vector2(0.05, 2.75), Vector2(-2.5, 2.9)])
	await r.until(func() -> bool: return main.hud.hint_text.contains("Tab"), 40.0, "the hint about the handkerchief")


## Down the lane past the shelter to the shop, and buys salt and matches.
func errand(curious := true) -> void:
	await beat("errand_out", 80.0)
	await r.go([Vector2(-3.7, 3.0), Vector2(-5.7, 3.05), Vector2(-7.0, 1.7), Vector2(-7.5, 1.5)])
	if curious:
		await listen("reader", 58.0)
	await r.go([Vector2(-6.4, 1.2), Vector2(-6.4, -9.0), Vector2(-5.2, -12.0), Vector2(-1.2, -12.6)])
	if curious:
		r.press(KEY_CTRL)
		await r.go([Vector2(2.6, -13.55)])
		await listen("lampman", 70.0)


func buy() -> void:
	await r.go([Vector2(6.9, -12.2)])
	await r.use("buy")
	await beat("errand_back", 60.0)


func way_home(curious := true) -> void:
	await r.go([Vector2(-5.0, -12.0), Vector2(-6.4, -9.0), Vector2(-6.4, 1.9), Vector2(-5.7, 3.05), Vector2(-3.9, 3.0), Vector2(-2.2, 2.75)])
	if curious:
		await listen("mother", 24.0)


func deliver() -> void:
	await r.go([Vector2(0.05, 2.6), Vector2(-0.2, 1.8)])
	await r.use("deliver")
	await r.until(func() -> bool: return main.story.beat == "tell" and main.story.kerchief != null, 40.0, "Father's question in July")
	await r.rest(0.3)


# ---------------------------------------------------------------- 14 August

func father_asks() -> void:
	await r.until(func() -> bool: return main.hud.aim_text != "" and main.story.beat == "august" and not main.story.speaking, 70.0, "Father's question in August")


func quiet_door(from_lane := false) -> void:
	if not from_lane:
		await r.go([Vector2(0.6, 3.3), Vector2(-1.9, 3.35), Vector2(-3.4, 3.05), Vector2(-5.6, 3.05)])
	await r.go([Vector2(-6.6, 3.9), Vector2(-7.15, 4.4)])
	r.press(KEY_CTRL)
	await r.rest(0.6)
	await r.use("knock")
	await r.rest(0.4)
	await r.use("knock")
	r.release(KEY_CTRL)
	await r.until(func() -> bool: return main.hud.aim_text == "Go in.", 20.0, "the open door")
	await r.go([Vector2(-7.6, 4.4), Vector2(-9.9, 4.3)])


## Through the gate and after the lamp: well behind it all the way, or ahead of everybody.
func behind_the_lamp(ahead := false) -> void:
	await r.go([Vector2(0.6, 3.3), Vector2(-1.9, 3.35), Vector2(-3.4, 3.05), Vector2(-5.6, 3.05), Vector2(-6.5, 1.5), Vector2(-6.4, -9.0), Vector2(-5.2, -12.0), Vector2(-1.9, -13.0)])
	await r.use("bar")
	await r.until(func() -> bool: return main.hud.aim_text == "Follow the lamp.", 30.0, "the open gate")
	if not ahead:
		await r.follow(main.story.person("lampman"), func() -> bool: return main.hud.aim_text == "", 80.0, "the end of the way")
		return
	await r.go([Vector2(-1.78, -13.4), Vector2(-1.78, -15.2), Vector2(-1.25, -16.4), Vector2(-2.35, -18.6), Vector2(-2.1, -20.9), Vector2(-0.4, -22.7),
			Vector2(2.4, -22.3), Vector2(5.3, -23.0), Vector2(8.6, -23.1), Vector2(12.0, -22.6), Vector2(15.6, -21.6), Vector2(18.0, -20.4)])


## Out of the house and down the lane with the family behind, as if to the gate, and then not.
func set_out_and_turn_back() -> void:
	await r.go([Vector2(0.6, 3.3), Vector2(-1.9, 3.35), Vector2(-3.4, 3.05), Vector2(-5.6, 3.05), Vector2(-6.5, 1.5), Vector2(-6.4, -8.0)])
	await r.rest(2.0)
	await r.go([Vector2(-6.4, 1.5)])


## Lamp, bar, and down on the ground. `from_corner` if Father stands in the far corner by now.
func until_dawn(from_corner := false) -> void:
	await r.go([Vector2(2.0, 1.4), Vector2(3.4, 1.3)] if from_corner else [Vector2(3.4, 1.3)])
	await r.use("lamp")
	await r.until(func() -> bool: return main.hud.aim_text.contains("Bar"), 20.0, "“Bar the lane door”")
	await r.go([Vector2(1.6, 3.2), Vector2(-1.0, 3.45), Vector2(-3.0, 2.75), Vector2(-3.8, 3.0)])
	await r.use("bar_door")
	await r.until(func() -> bool: return main.hud.aim_text.contains("Sit"), 20.0, "“Sit down by Grandfather”")
	await r.go([Vector2(-3.0, 2.75), Vector2(-1.0, 3.45), Vector2(1.6, 3.2), Vector2(2.0, 0.6)])
	await r.use("sit")


## Hears out the talk that is going on somewhere in August, until a thing is known in full.
func overhear(at: Array, who: String, id: String, limit := 80.0) -> void:
	if not at.is_empty():
		await r.go(at)
	r.press(KEY_CTRL)
	await r.rest(0.3)
	r.face(main.story.person(who).eyes())
	r.press(KEY_E)
	await r.until(func() -> bool: return main.story.knots.parts(id) == Facts.ALL and main.story.knots.month(id) == Facts.AUGUST, limit, "hearing about “%s”" % id)
	r.release(KEY_E)
	r.release(KEY_CTRL)
	await r.rest(0.4)


## Goes out until Mother and Father feel alone, creeps back in and hears what they say.
func overhear_parents() -> void:
	await r.go(OUT_AND_WAIT)
	await r.until(func() -> bool: return main.story.talks.size() == 3, 30.0, "Mother and Father talking at home")
	r.press(KEY_CTRL)
	await r.go(BACK_IN_QUIETLY)
	await overhear([], "father", "noise_passes")


## Turns the last pages and comes back to the cover.
func last_pages() -> void:
	await r.until(func() -> bool: return main.story.reading(), 200.0, "the last pages")
	for i in 4:
		await r.rest(0.9)
		await r.tap(KEY_E)
		await r.rest(0.7)
	await r.until(func() -> bool: return main.at == COVER, 12.0, "the cover after the last page")
