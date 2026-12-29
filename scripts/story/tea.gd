extends Node3D
## Two sisters' make-believe tea stall. The order of service matters. The first
## customer pays with a promise, and the youngest insists on keeping the account.
const Mill := preload("res://scripts/story/mill.gd")
const ShopTray := preload("res://scripts/world/detail/shop_tray.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const TRAY := Vector3(2.71, 0.014, 0.86)
const CUSTOMERS := ["mother", "father", "grandfather"]
const PLACES := {
	"grandfather": Vector3(2.20, 0.41, -1.78),
	"mother": Vector3(4.60, 1.07, -1.18),
	"father": Vector3(3.37, 0.015, 1.14),
}
const FAMILY := {"mother": "Mother", "father": "Father", "grandfather": "Grandfather"}
const FIRST := {
	"grandfather": [
		["grandfather", "Put it in my account."],
		["sister", "You haven't got an account."],
		["grandfather", "Then I owe you a ride on my shoulders. All the way to the shop."],
		["sister", "And back."],
	],
	"mother": [
		["mother", "How much?"],
		["sister", "One story. The one where you cut your own plait."],
		["mother", "After supper. And only if you let me finish it this time."],
		["sister", "I know a better ending."],
	],
	"father": [
		["father", "I left my purse in my other shirt."],
		["sister", "You've only got one shirt."],
		["father", "Will you take a lesson in riding my bicycle?"],
		["sister", "You have to keep hold of the seat."],
	],
}
const NEXT := {
	"grandfather": [["grandfather", "Too hot."], ["sister", "You haven't tried it."], ["grandfather", "I burnt my moustache trying."]],
	"mother": [["mother", "Who put salt in mine?"], ["sister", "It costs extra to take it out."]],
	"father": [["father", "Two sugars, please."], ["sister", "One. I've eaten the other."]],
}
const DEBTS := {
	"grandfather": "a ride on Grandfather's shoulders, there and back",
	"mother": "the end of Mother's story about the plait",
	"father": "a bicycle lesson with Father holding the seat",
}
const OPEN := [
	["sister", "Billo, come here!"],
	["child", "Who told you my name was Billo?"],
	["sister", "I did. I'm the shopkeeper. You're Billo. We've got three cups."],
	["child", "And no tea."],
	["sister", "Shh. The first customer pays for everybody."],
]
const RATTLE := [
	["sister", "There's a little noise when you do it."],
	["child", "My kara. Mother wore it when she was my size."],
	["sister", "She wasn't."],
	["child", "Wasn't what?"],
	["sister", "Your size."],
]
const CLOSE := [
	["child", "And if they forget to pay?"],
	["sister", "I'll tap the cup. You answer."],
]
const REPLY := [["one", "Once, with my nail."], ["two", "Twice, with the spoon."], ["three", "Three little taps, very fast."]]
const CODE := {"one": 1, "two": 2, "three": 3}

var story: Node
var cups: Array[Node3D] = []
var _served := ""
var _hand: Offer
var _up := 0.0
var _out := 0.0
var _active := false


func _process(_delta: float) -> void:
	if _active:
		_hand.present(story.player.camera, _up, _out)


# The hand is composed relative to the camera. A cast shadow should
# only appear once the cup is standing in the room.
static func _held(cup: Node3D, taken: bool) -> void:
	for mesh: MeshInstance3D in cup.get_children():
		if taken and mesh.is_in_group(Craft.SMALL):
			mesh.remove_from_group(Craft.SMALL)
		elif not taken and not mesh.is_in_group(Craft.SMALL):
			mesh.add_to_group(Craft.SMALL)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if taken else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _take(cup: Node3D) -> void:
	if _hand == null:
		_hand = Offer.new()
		add_child(_hand)
	_held(cup, true)
	cup.reparent(_hand, false)
	cup.transform = Transform3D.IDENTITY
	_up = 0.0
	_out = 0.0
	_active = true
	while _up < 1.0:
		_up = minf(1.0, _up + (await story.ticked) / 0.46)


func _give(cup: Node3D, to: String) -> void:
	story.person(to).gaze = cup
	while _out < 1.0:
		_out = minf(1.0, _out + (await story.ticked) / 0.61)
	_active = false
	_hand.visible = false
	cup.reparent(self, false)
	cup.position = PLACES[to]
	_held(cup, false)
	story.sounds.play("cup", cup.position)


## The same three cups wait for Kiran in the opening and in play.
func lay_table(served: Array) -> ShaderMaterial:
	var plate := ShopTray.place(self, TRAY, served.size())
	for i in 3:
		var cup := tumbler(self, i)
		if i < served.size():
			cup.position = PLACES[served[i]]
		else:
			cup.position = TRAY + Vector3(0.091, 0.0057, 0.0).rotated(Vector3.UP, i * TAU / 3.0)
		cups.append(cup)
	return plate


## Only resume steps consistent with cups actually served. Earlier saves have
## just the list of customers. Preserve their original behaviour.
static func resume_step(mark: Variant, d: RefCounted) -> String:
	if not mark is String:
		return ""
	if d.tap != "":
		return "signal" if mark == "signal" else ""
	if d.tea.is_empty():
		return mark if mark in ["greeting", "serve"] else ""
	if mark == "promise":
		return "promise"
	return "question" if mark == "question" and d.tea.size() == 3 else "serve"


func _mark(step: String) -> void:
	story.counter_step = step
	story._keep()


func _payment(served: Array) -> void:
	var who: String = served.back()
	if served.size() == 2:
		await story.wait(0.12)
		story.sounds.play("kara")
		await story.say(RATTLE)
	await story.say(FIRST[who] if served.size() == 1 else NEXT[who])
	story.look_ahead()
	_mark("serve")


func play(s: Node) -> void:
	story = s
	# She turns away from the radio and makes a shop of the open yard.
	s.person("sister").turn_to(TRAY)
	s.person("sister").gaze = s.player
	s.person("father").turn_to(TRAY)
	var d: RefCounted = s.doings
	var plate := lay_table(d.tea)
	if d.tea.is_empty() and s.counter_step == "":
		s.hud.aim("My sister wants me to play shop. She’s sitting by the radio.")
		Mill.new().offer(s,s.stage.mill)
		s.add_spot("shop_game", "play shop with my sister", s.person("sister"), func() -> void: _served = "sister").reaching(2.4)
		await s.until(func() -> bool: return _served != "")
		s.drop_spot("shop_game")
		s.drop_spot("mill")
		s.hud.at_the_counter()
		_mark("greeting")
	if s.counter_step == "greeting":
		# Shop is played on the ground. From there her sister's face is level with hers, and the grown-ups stand over both.
		s.player.seat_eye = 0.94
		await s.say(OPEN)
		s.player.seat_eye = 0.0
		s.look_ahead()
		_mark("serve")
	if s.counter_step == "promise":
		await _payment(d.tea)
	while d.tea.size() < 3:
		var customers := []
		_served = ""
		var cup := cups[d.tea.size()]
		plate.set_shader_parameter("served",d.tea.size()+1)
		await _take(cup)
		for who: String in CUSTOMERS:
			if who in d.tea:
				continue
			customers.append(FAMILY[who])
			s.person(who).gaze = s.player
			var counter: RefCounted = s.add_spot("serve_" + who, "pour tea for " + FAMILY[who], s.person(who), _serve.bind(who))
			counter.reaching(2.25).holding(0.5)
			counter.approach = "Step closer to " + FAMILY[who]
		s.hud.aim("Who pays for the tea? Serve someone first." if d.tea.is_empty() else "Tea for " + " and ".join(customers) + ".")
		await s.until(func() -> bool: return _served != "")
		for who: String in CUSTOMERS:
			s.drop_spot("serve_" + who)
		s.hud.aim("")
		await _give(cup, _served)
		d.tea.append(_served)
		_mark("promise")
		await _payment(d.tea)
	s.hud.aim("")
	if d.tap == "":
		if s.counter_step != "question":
			await s.say(CLOSE)
			s.sounds.play("cup", TRAY)
			await s.wait(0.6)
			_mark("question")
		d.tap = await s.ask(REPLY)
		_mark("signal")
	await taps(s, d.tap)
	await s.say([["sister", "Now even if it's dark I'll know it's you."]])
	s.look_ahead()
	_mark("")
	s.person("father").turn_to(Vector3(4.7, 0, -0.34))
	s.person("sister").turn_to(Vector3(4.7, 0, -0.34))


func _serve(who: String) -> void:
	_served = who


static func tumbler(parent: Node3D, i: int) -> Node3D:
	var kit := Craft.new(41 + i)
	kit.steady = true
	Things.tumbler(kit)
	kit.ring("brassware", Vector3(0,0.116,0), Vector3.UP,0.0384,0.0019,Color(1.44,1.47,1.33),36)
	kit.ring("brassware", Vector3(0,0.006,0), Vector3.UP,0.028,0.001,Color(1.22,1.21,1.25),32)
	kit.ring("rust", Vector3(0,0.099,0), Vector3.UP,0.0359,0.00044,Color(0.53,0.39,0.23),32)
	for j in i + 1:
		kit.ring("rust", Vector3(0, 0.09 - 0.006 * j, 0), Vector3.UP, 0.0354 - 0.0005 * j, 0.0012, Color(0.22,0.11,0.040))
	return kit.hang(parent, "BrassCup")


static func taps(s: Node, code: String, on_tap := Callable()) -> void:
	var n: int = CODE.get(code, 2)
	s.hud.say("", ["", "( One tap )", "( Two taps )", "( Three taps )"][n], 1.3)
	# Only the last reply is made with both of her hands round a full cup.
	var sound := "cup_full" if on_tap.is_valid() else ("cup_spoon" if n == 2 else "cup_nail")
	for i in n:
		if on_tap.is_valid():
			on_tap.call()
		s.sounds.play(sound, null, -3.0 if i == 0 else (-5.0 if i == 1 else -2.5))
		# A quick pair and then the third. Keep the entire signal the same length.
		await s.wait([0.14, 0.20, 0.17][i] if n == 3 else 0.32)
	await s.wait(0.8)
