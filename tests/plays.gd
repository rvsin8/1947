extends RefCounted
## The ways a player can take through the story, walked by the robot. Each returns when the next part
## of the story has begun.

const Fields := preload("res://scripts/world/detail/fields.gd")
const Road := preload("res://scripts/story/passage_time.gd")
const East := preload("res://scripts/world/east.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Robot := preload("res://tests/robot.gd")
const Ways := preload("res://scripts/world/ways.gd")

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

# 10 August: how to get from the middle of the courtyard to each thing. The way back is the same.
const YARD := Vector2(0.6, 0.6)
const TO_THING := {
	"key": [Vector2(1.6, 1.6), Vector2(3.4, 1.6)],
	"seeds": [Vector2(1.2, -0.2)],
	"pot": [Vector2(0.8, -1.7), Vector2(0.9, -2.9)],
	"blanket": [Vector2(0.8, -1.7), Vector2(1.5, -2.6)],
	"papers": [Vector2(0.8, -1.7), Vector2(0.4, -2.75), Vector2(-1.3, -2.85)],
	"doll": [Vector2(1.6, 0.9)],
}
const TO_CLOTH: Array[Vector2] = [Vector2(-1.0, -0.6)]
const OUT_ON_SUNDAY: Array[Vector2] = [Vector2(0.05, 1.8), Vector2(0.05, 2.75), Vector2(-1.9, 3.3), Vector2(-3.4, 3.05), Vector2(-5.5, 3.0)]
const TO_NEIGHBOUR: Array[Vector2] = [Vector2(-6.3, 4.1)]
const TO_READER: Array[Vector2] = [Vector2(-6.4, 1.4), Vector2(-7.4, 0.0)]
const TO_CARTER: Array[Vector2] = [Vector2(-7.3, -1.2), Vector2(-7.9, -2.1)]
const HOME_FROM_CARTER: Array[Vector2] = [Vector2(-7.3, -1.2), Vector2(-6.4, 1.2), Vector2(-5.7, 3.05), Vector2(-3.9, 3.0), Vector2(-2.2, 2.75)]

var r: Robot
var main: Node


func _init(robot: Robot) -> void:
	r = robot
	main = robot.main


func beat(name: String, limit := 60.0) -> bool:
	return await r.until(func() -> bool: return main.story != null and main.story.beat == name, limit, "the part “%s”" % name)


## Listens with E held for some seconds, low down, looking at somebody.
func listen(to: String, seconds: float) -> void:
	await r.go_low(true)
	await r.rest(0.4)
	r.face(main.story.person(to).eyes())
	r.press(KEY_E)
	await r.rest(seconds)
	r.release(KEY_E)
	await r.go_low(false)
	await r.rest(0.4)


## Gives an answer once somebody waits for one, with the keys.
func answer(id: String, limit := 40.0) -> void:
	if not await r.until(func() -> bool: return main.story.reply != null, limit, "somebody who waits for an answer"):
		return
	await r.rest(0.5)
	var found := false
	for b: Button in main.story.reply._buttons:
		if b.name == "Say_" + id:
			b.grab_focus()
			found = true
	if not found:
		r.trouble("“%s” is not among the answers" % id)
	await r.tap(KEY_E)
	await r.rest(0.2)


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

## Play the new tea service, then return to the radio without skipping either interaction.
func first_tea(curious := true) -> void:
	await r.go([Vector2(2.0, 1.08)])
	var plate: Node = main.story.find_child("SistersTray",true,false)
	if plate == null or not plate.has_node("phulkari") or not plate.has_node("brassware"):
		r.trouble("the little shop has no embroidered cloth or tray")
		return
	var metal: ShaderMaterial = plate.get_node("brassware").material_override
	if metal.get_shader_parameter("served") != 0:
		r.trouble("the tray should begin with three cups")
	await r.use("shop_game")
	await r.until(func() -> bool: return main.hud.aim_text.begins_with("Who pays"), 50.0, "the sisters play shop")
	await r.go([Vector2(2.50, -0.36)])
	for who: String in (["mother", "father", "grandfather"] if curious else ["grandfather", "mother", "father"]):
		await r.until(func() -> bool: return not main.story.speaking and main.story.spots.any(func(spot: RefCounted) -> bool: return spot.id == "serve_" + who), 42.0, "ready for the next cup")
		if metal.get_shader_parameter("served") != main.story.doings.tea.size()+1:
			r.trouble("an empty place on the tray should remain where the cup came from")
		await r.use("serve_" + who, 40.0)
	await answer("three" if curious else "one", 55.0)
	await r.until(func() -> bool: return not main.story.speaking, 20.0, "back to the radio")
	await r.go([Vector2(1.0, 1.8)])


## From the courtyard to Mother's handkerchief. With `curious` false the child hears nothing on purpose.
func whisper(curious := true) -> void:
	await first_tea(curious)
	await r.until(func() -> bool: return main.hud.hint_text.contains("Ctrl"), 90.0, "the hint about going down low")
	await r.go_low(true)
	await beat("whisper")
	await r.go([Vector2(-0.1, 1.72), Vector2(-3.0, 1.72)])
	await r.until(func() -> bool: return not main.story.talks.is_empty(), 40.0, "the whisper at the door")
	if curious:
		r.face(main.story.person("mother").eyes())
		r.press(KEY_E)
	await beat("handkerchief", 180.0)
	r.release(KEY_E)
	await r.go_low(false)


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
		await r.go_low(true)
		await r.go([Vector2(2.6, -13.55)])
		await listen("lampman", 90.0)


func buy(coin := "chickpeas") -> void:
	await r.go([Vector2(6.9, -12.2)])
	await r.use("buy")
	await answer(coin)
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


# ---------------------------------------------------------------- 10 August

## Picks one thing up and lays it in the cloth.
func pack(id: String) -> void:
	await fetch(id)
	await r.go(TO_CLOTH)
	await r.use("lay")
	await r.rest(0.3)
	await r.until(func() -> bool: return not main.story.speaking, 12.0, "what Mother says about it")
	await r.go([YARD])


func fetch(id: String) -> void:
	var way: Array = TO_THING[id]
	await r.go(way)
	await r.use("take_" + id)
	await r.until(func() -> bool: return not main.story.speaking, 12.0, "what somebody says about it")
	var back := way.duplicate()
	back.reverse()
	await r.go(back.slice(1) + [YARD])


## From the first words of that morning until the bundle is tied and the door stands open.
func three_things(ids: Array) -> void:
	await beat("bundle", 60.0)
	await r.until(func() -> bool: return main.hud.aim_text.contains("0 of 3"), 40.0, "Mother's question what to take")
	for id: String in ids:
		await pack(id)
	await r.go(TO_CLOTH)
	await r.use("done")
	await r.until(func() -> bool: return main.stage.lane.home_door.is_open, 60.0, "the open door")


## Goes up to somebody and tells them one thing, or that the blankets are being aired.
func tell(who: String, what: String) -> void:
	await r.use("bye_" + who)
	await answer(what)
	await r.until(func() -> bool: return not main.story.speaking, 40.0, "what %s says to it" % who)


## Through the lane and back. `words` says who is told what; whoever is not named is left alone.
func goodbyes(words: Dictionary, curious := true) -> void:
	await r.go(OUT_ON_SUNDAY)
	for stop: Array in [["neighbour", TO_NEIGHBOUR], ["reader", TO_READER], ["carter", TO_CARTER]]:
		await r.go(stop[1])
		if words.has(stop[0]):
			await tell(stop[0], words[stop[0]])
	await r.go(HOME_FROM_CARTER)
	if curious:
		await listen("mother", 55.0)


## Default fast-forward is the crossing route. Pass false when the test
## itself must play the timetable and 8:40 departure, preserving both paths.
func home_on_sunday(miss_without_board := true) -> void:
	await r.go([Vector2(0.05, 2.6), Vector2(-0.2, 1.8)])
	await r.use("home")
	await beat("train", 60.0)
	if not miss_without_board:
		return
	await r.until(func() -> bool: return main.player.can_move, 80.0, "getting out of bed")
	# This route leaves the timetable unchallenged. Advance the town at bench speed.
	main.story.morning.clock.rush = 5.0
	await beat("august", 330.0)


# ---------------------------------------------------------------- 14 August

func father_asks() -> void:
	await r.until(func() -> bool: return main.hud.aim_text != "" and main.story.beat == "august" and not main.story.speaking, 70.0, "Father's question in August")


func quiet_door(from_lane := false) -> void:
	await to_quiet_door(from_lane)
	await knock_and_go_in()


func to_quiet_door(from_lane := false) -> void:
	if not from_lane:
		await r.go([Vector2(0.6, 3.3), Vector2(-1.9, 3.35), Vector2(-3.4, 3.05), Vector2(-5.6, 3.05)])
	await r.go([Vector2(-6.6, 3.9), Vector2(-7.15, 4.4)])


func knock_and_go_in() -> void:
	await r.go_low(true)
	await r.rest(0.6)
	await r.use("knock")
	await r.rest(0.4)
	await r.use("knock")
	await r.until(func() -> bool: return main.hud.aim_text == "Go in.", 20.0, "the open door")
	# The toggle locks during the neighbour’s greeting.
	await r.go_low(false)
	await r.go([Vector2(-7.6, 4.4), Vector2(-9.9, 4.3)])


## Through the gate and after the lamp: well behind it all the way, or ahead of everybody.
func behind_the_lamp(ahead := false) -> void:
	await r.go([Vector2(0.6, 3.3), Vector2(-1.9, 3.35), Vector2(-3.4, 3.05), Vector2(-5.6, 3.05), Vector2(-6.5, 1.5), Vector2(-6.4, -9.0), Vector2(-5.2, -12.0), Vector2(-1.9, -13.0)])
	await r.use("bar")
	await answer("unknown", 60.0)
	if not main.story.grandfather_settled():
		await fetch_grandfather()
	await r.until(func() -> bool: return main.hud.aim_text == "Follow the lamp.", 40.0, "the open gate")
	if not ahead:
		await r.follow(main.story.person("lampman"), func() -> bool: return main.hud.aim_text == "", 80.0, "the end of the way")
		return
	await r.go([Vector2(-1.78, -13.4), Vector2(-1.78, -15.2), Vector2(-1.25, -16.4), Vector2(-2.35, -18.6), Vector2(-2.1, -20.9), Vector2(-0.4, -22.7),
			Vector2(2.4, -22.3), Vector2(5.3, -23.0), Vector2(8.6, -23.1), Vector2(12.0, -22.6), Vector2(15.6, -21.6), Vector2(18.0, -20.4)])


## He has stopped a few steps back; the child goes and takes his hand.
func fetch_grandfather() -> void:
	await r.until(func() -> bool: return main.hud.aim_text.contains("Go back"), 60.0, "Grandfather stopping at the gate")
	var old: Vector3 = main.story.person("grandfather").global_position
	var way := Vector2(old.x, old.z)
	await r.go([way + (Vector2(r.at().x, r.at().z) - way).limit_length(1.2)])
	await r.use("grandfather")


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
	await r.go_low(true)
	await r.rest(0.3)
	r.face(main.story.person(who).eyes())
	r.press(KEY_E)
	await r.until(func() -> bool: return main.story.knots.parts(id) == Facts.ALL and main.story.knots.month(id) == Facts.AUGUST, limit, "hearing about “%s”" % id)
	r.release(KEY_E)
	await r.go_low(false)
	await r.rest(0.4)


## Goes out until Mother and Father feel alone, creeps back in and hears what they say.
func overhear_parents() -> void:
	await r.go(OUT_AND_WAIT)
	await r.until(func() -> bool: return main.story.talks.size() == 3, 30.0, "Mother and Father talking at home")
	await r.go_low(true)
	await r.go(BACK_IN_QUIETLY)
	await overhear([], "father", "noise_passes")


## Goes along with whatever the night still asks, up to the last pages.
func until_reading() -> void:
	for i in ceili(260.0 / r.STEP):
		if main.story.reading():
			return
		if main.story.reply != null:
			await answer("unknown")
		await r.step()
	r.trouble("waited in vain for the last pages")


## The page about the night, then 17 August, with a card written at once from what the child knows.
func on_to_the_line(card: Array = ["well", "", "today"]) -> void:
	await until_reading()
	await turn_page()
	await beat("line", 12.0)
	await look_round()
	await write_card(card)
	await give_card()


## Until the child can walk about on that day.
func look_round() -> void:
	await r.until(func() -> bool: return main.hud.aim_text.contains("Look round first"), 70.0, "Mother's card")


## Goes to Mother and writes: what, how, when. "" leaves a line out.
func write_card(card: Array) -> void:
	await r.go([Vector2(18.4, -20.0)] if main.story.way == "gate" else [Vector2(2.2, 0.8), Vector2(2.9, -0.2)])
	await r.use("write")
	await answer(card[0])
	if card[0] != "well":
		await answer(card[1] if card[1] != "" else "none")
	await answer(card[2] if card[2] != "" else "none")


func give_card() -> void:
	await r.until(func() -> bool: return main.hud.aim_text.contains("to the lampman"), 40.0, "a card that is ready")
	await r.go([Vector2(18.6, -21.2)] if main.story.way == "gate" else [Vector2(2.2, 0.8), Vector2(1.3, 1.9), Vector2(0.05, 2.75), Vector2(-2.2, 2.9), Vector2(-3.4, 3.05)])
	await r.use("give_card")


func turn_page() -> void:
	await r.rest(0.9)
	await r.tap(KEY_E)
	await r.rest(0.7)



func east_walk(points: Array) -> bool:
	var world := []
	for here: Vector2 in points:
		world.append(here+Vector2(East.ORIGIN.x,East.ORIGIN.z))
	return await r.go(world)


func offer(id: String, limit := 72.0) -> bool:
	var ready := func() -> bool:
		for spot: RefCounted in main.story.spots:
			if spot.id == id and spot.offered():
				return true
		return false
	if await r.until(ready,limit,"being offered "+id):
		return true
	var j: RefCounted = main.story.journey
	print("  Waiting at ",r.at(),", beat ",main.story.beat,", step ",j.step,", offer ",j.road.offer,", carry ",j.road.scrap,", response ",j.message,", aim ",main.hud.aim_text,", prompt ",main.hud.prompt_text,", speech ",main.hud.spoken,", reply ",main.story.choosing())
	return false


func travel(what := "") -> bool:
	if main.story.beat=="crossing":
		return true
	if not await beat("passage",680.0):
		return false
	if not await r.until(func() -> bool: return main.story.passage.live and main.player.can_move,48.0,"the road to Amritsar"):
		return false
	var road: Road = main.story.journey.road
	if main.story.journey.by_rail():
		if what!="" and road.offer=="":
			if not await r.until(func() -> bool: return road.time>=Road.AT_HALT,57,"the train stands at the blue shelter"):
				return false
			if not await r.go([Vector2(194,53.76)]) or not await offer("naseem") or not await r.use("naseem"):
				return false
			await answer(what,50.0)
		if not await offer("down1",142.0):
			return false
		if not await r.go([Vector2(420,53.76)]) or not await r.use("down1"):
			return false
	else:
		var way := []
		for point in Fields.ROUTE:
			if point.x>r.at().x+0.15 and point.x<405:
				if what!="" and road.offer=="" and r.at().x<194.5 and point.x>194.0:
					way.append(Vector2(194.1,45.48))
					if not await r.go(way) or not await offer("naseem",4.0) or not await r.use("naseem"):
						return false
					await answer(what,50.0)
					way = []
				way.append(point)
		way.append(Vector2(407.83,47))
		if not await r.go(way):
			return false
	return await beat("crossing",8.0)


func arrive_east(name := "first") -> bool:
	if not await travel():
		return false
	if not await beat("crossing",100.0) or not await offer("names"):
		return false
	if not main.story.journey.by_rail():
		var way := [Vector2(10.33,3.62),Vector2(5.2,3.75),Vector2(0,3.95)] if r.at().x>420 else [Vector2(-10.5,6.62),Vector2(-7.9,4.02),Vector2(-4.38,3.86),Vector2(0,3.95)]
		if not await east_walk(way):
			return false
	if not await east_walk([Vector2(0,3.0)]) or not await r.use("names"):
		return false
	await answer(name,65.0)
	return await offer("fill")


func fill_cup() -> bool:
	if not await east_walk([Vector2(1,3.96),Vector2(4.37,3.94),Vector2(5.56,0.52)]):
		return false
	if not await r.use("fill") or not await offer("drink"):
		return false
	return true


func drink(what := "stitch") -> bool:
	if not await east_walk([Vector2(4.62,3.8),Vector2(-4.52,3.76),Vector2(-4.85,-0.28)]):
		return false
	if not await r.use("drink") or not await offer("blue"):
		return false
	if not await east_walk([Vector2(-4.8,3.78),Vector2(0.23,3.75),Vector2(0,2.68)]):
		return false
	if not await r.use("blue"):
		return false
	if main.story.journey.road.scrap!="given":
		await answer(what)
	return await offer("arch")


func change_line(id: String) -> bool:
	if not await r.use("edit"):
		return false
	await answer(id)
	return await offer("arch")


func pass_arch(claim := "aunt") -> bool:
	if claim == "back":
		if not await east_walk([Vector2(0,4),Vector2(-8.34,3.81),Vector2(-9.95,-6.42)]):
			return false
		if not await r.use("short"):
			return false
	else:
		if not await east_walk([Vector2(0.31,3.96),Vector2(3.75,3.72),Vector2(3.44,0.24),Vector2(0,-3),Vector2(0,-5.96)]):
			return false
		if not await r.use("arch"):
			return false
		await answer(claim,75.0)
	if not await offer("third"):
		return false
	if main.story.journey.by_washing():
		if claim!="back" and not await east_walk([Vector2(-3.4,-5.60),Vector2(-9.9,-5.7)]):
			return false
		return await east_walk([Vector2(-10,-7.6),Vector2(-10,-10.3),Vector2(-2,-12.7),Vector2(0,-15)])
	return await east_walk([Vector2(0,-9.5),Vector2(0,-14.3)])


func find_home(others := false) -> bool:
	if others:
		if not await east_walk([Vector2(-5.9,-18.24),Vector2(-6,-20.75)]) or not await r.use("first"):
			return false
		if not await offer("third") or not await east_walk([Vector2(-3.54,-19.15),Vector2(0,-20.68)]) or not await r.use("second"):
			return false
		if not await offer("third"):
			return false
	if not await east_walk([Vector2(5.98,-19.69),Vector2(6,-20.88)]) or not await r.use("third"):
		return false
	if not await offer("in") or not await east_walk([Vector2(6.0,-23.30)]) or not await r.use("in"):
		return false
	if main.story.journey.returns_at_night():
		var whom := "father" if main.story.journey.separates() else "mother"
		if not await evening(whom):
			return false
	return await offer("secret",108.0)


func evening(whom: String, taps := 2) -> bool:
	if not await offer("brass",63.0):
		return false
	if taps:
		if not await east_walk([Vector2(6.175,-23.42)]):
			return false
		for i in taps:
			if not await r.use("brass"):
				return false
		if not await east_walk([Vector2(7.18,-26.21)]):
			return false
	if not await offer("meet_"+whom):
		return false
	if whom!="mother" and not await east_walk([Vector2(5.87,-26.11)]):
		return false
	return await r.use("meet_"+whom)


func tea_again(ritual := "human",tap := "two") -> bool:
	if not await east_walk([Vector2(5.84,-26.94)]) or not await r.use("secret"):
		return false
	await answer(tap)
	if not await offer("book",101.0) or not await r.use("book"):
		return false
	await answer(ritual,80.0)
	if not await offer("pour") or not await r.use("pour"):
		return false
	await until_reading()
	return main.story.beat == "after"


# ---------------------------------------------------------------- 13 August

## Goes somewhere by the ways through the quarter: the name of a point, or a place.
func walk_to(to: Variant, hurry := false) -> bool:
	var net := Ways.new()
	var place: Vector3 = Ways.at(to) if to is String else to
	var way := net.way(main.player.position, place).map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z))
	if hurry:
		r.press(KEY_SHIFT)
	var came: bool = await r.go(way, 0.35)
	if hurry:
		r.release(KEY_SHIFT)
	return came


## The minute by the station clock.
func minute() -> float:
	return main.story.morning.clock.minute if main.story != null and main.story.morning != null else 1e9


func wait_for(when: float) -> void:
	await r.until(func() -> bool: return minute() >= when, 900.0, "%d minutes past seven" % int(when - 420.0))


## Nobody is talking to the child, and nobody waits for an answer.
func quiet(limit := 60.0) -> void:
	await r.rest(0.2)
	await r.until(func() -> bool: return main.story == null or not (main.story.speaking or main.story.choosing()), limit, "the end of a talk")
	await r.rest(0.1)


func get_up() -> void:
	await r.until(func() -> bool: return main.story.morning != null and main.story.morning.home != null and main.player.can_move, 90.0, "getting up on Wednesday")


## Mother's two things. `keep` ties the house into the handkerchief.
func two_things(keep := false) -> void:
	await r.go([Vector2(0.1, 0.4), Vector2(0.3, -1.6)])
	for i in 2:
		await r.use("mother")
		await quiet()
	if keep:
		await tie("aunt_house")


## Listens at the counter until it knows about the train what there is to know: that, how, and since when.
func hear_lampman() -> void:
	await walk_to(Vector3(4.6, -0.1, -12.0), true)
	r.face(main.story.person("lampman").eyes())
	await r.until(func() -> bool: return main.story.knots.parts("train_lamp") == Facts.ALL, 90.0, "all three things about the train")


## Back home to Father, who believes it now.
func tell_father(with := "father") -> void:
	await walk_to(Vector3(0.5, 0, 2.2), true)
	await r.use("father")
	await answer("train")
	if minute() < 8 * 60 + 12:
		await answer(with)
	await quiet()


## Up the steps and onto the train, by the door where the family stands.
func get_in() -> void:
	await walk_to("our_door", true)
	await r.go([Vector2(-13.18, 52.7), Vector2(-13.18, 53.9)], 0.3)


func journey() -> bool:
	if not await arrive_east() or not await fill_cup() or not await drink():
		return false
	if not await pass_arch() or not await find_home() or not await tea_again():
		return false
	return true


## Turns the last pages by way of the seventeenth and Amritsar, if still to come.
func last_pages() -> void:
	if main.story.beat not in ["train","line","passage","crossing","after"]:
		await on_to_the_line()
	if main.story.beat != "after" and not await journey():
		return
	await until_reading()
	# Turn over every leaf, including continuations in large print.
	for i in 48:
		if main.at!=PLAY or not main.story.reading():
			break
		await turn_page()
	await r.until(func() -> bool: return main.at == COVER,12.0,"the cover after the shop book")
