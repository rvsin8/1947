extends Node3D
## Two sisters' make-believe tea stall. The order of service matters. The first
## customer pays with a promise, and the youngest insists on keeping the account.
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
const CLOSE := [
	["child", "And if they forget to pay?"],
	["sister", "I'll tap the cup. You answer."],
]
const REPLY := [["one", "Once, with my nail."], ["two", "Twice, with the spoon."], ["three", "Three little taps, very fast."]]
const CODE := {"one": 1, "two": 2, "three": 3}

var story: Node
var cups: Array[Node3D] = []
var _served := ""


func play(s: Node) -> void:
	story = s
	# She turns away from the radio and makes a shop of the open yard.
	s.person("sister").turn_to(TRAY)
	s.person("sister").gaze = s.player
	s.person("father").turn_to(TRAY)
	var d: RefCounted = s.doings
	var kit := Craft.new(27)
	Things.plate(kit, 0.20)
	var tray := kit.hang(self, "SistersTray")
	tray.position = TRAY
	for i in 3:
		var cup := tumbler(self, i)
		if i < d.tea.size():
			cup.position = PLACES[d.tea[i]]
		else:
			cup.position = TRAY + Vector3(0.091, 0.01, 0.0).rotated(Vector3.UP, i * TAU / 3.0)
		cups.append(cup)
	if d.tea.is_empty():
		s.hud.aim("My sister wants me to play shop. She’s sitting by the radio.")
		s.add_spot("shop_game", "play shop with my sister", s.person("sister"), func() -> void: _served = "sister").reaching(2.4)
		await s.until(func() -> bool: return _served != "")
		s.drop_spot("shop_game")
		await s.say(OPEN)
		s.look_ahead()
	while d.tea.size() < 3:
		var customers := []
		_served = ""
		for who: String in CUSTOMERS:
			if who in d.tea:
				continue
			customers.append(FAMILY[who])
			s.person(who).gaze = s.player
			s.add_spot("serve_" + who, "pour tea for " + FAMILY[who], s.person(who), _serve.bind(who)).reaching(2.25).holding(0.5)
		s.hud.aim("Who pays for the tea? Serve someone first." if d.tea.is_empty() else "Tea for " + " and ".join(customers) + ".")
		await s.until(func() -> bool: return _served != "")
		for who: String in CUSTOMERS:
			s.drop_spot("serve_" + who)
		var cup := cups[d.tea.size()]
		cup.position = PLACES[_served]
		s.sounds.play("cup", cup.position)
		d.tea.append(_served)
		s._keep()
		await s.say(FIRST[_served] if d.tea.size() == 1 else NEXT[_served])
		s.look_ahead()
	s.hud.aim("")
	await s.say(CLOSE)
	s.sounds.play("cup", TRAY)
	await s.wait(0.6)
	d.tap = await s.ask(REPLY)
	s._keep()
	await taps(s, d.tap)
	await s.say([["sister", "Now even if it's dark I'll know it's you."]])
	s.look_ahead()
	s.person("father").turn_to(Vector3(4.7, 0, -0.34))
	s.person("sister").turn_to(Vector3(4.7, 0, -0.34))


func _serve(who: String) -> void:
	_served = who


static func tumbler(parent: Node3D, i: int) -> Node3D:
	var kit := Craft.new(41 + i)
	Things.tumbler(kit)
	for j in i + 1:
		kit.ring("rust", Vector3(0, 0.09 - 0.006 * j, 0), Vector3.UP, 0.036 - 0.0005 * j, 0.0015, Color(0.26,0.15,0.08))
	return kit.hang(parent, "BrassCup")


static func taps(s: Node, code: String) -> void:
	var n: int = CODE.get(code, 2)
	s.hud.say("", ["", "( One tap )", "( Two taps )", "( Three taps )"][n], 1.3)
	for i in n:
		s.sounds.play("cup")
		await s.wait(0.17 if n == 3 else 0.32)
	await s.wait(0.8)
