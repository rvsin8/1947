extends RefCounted
## Records facts, never displayed strings. Once the boy takes his copy, nothing
## can change that sheet. Erasing the board will still protect the next reader.
const Text := preload("res://scripts/story/script_text.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const Rubbing := preload("res://scripts/story/rubbing.gd")
const Footbridge := preload("res://scripts/world/landmarks/footbridge.gd")
const Company := preload("res://scripts/story/company.gd")
const PassageTime := preload("res://scripts/story/passage_time.gd")
const Homecoming := preload("res://scripts/story/homecoming.gd")
const Dyer := preload("res://scripts/story/dyer.gd")
const Search := preload("res://scripts/story/search.gd")
const Tea := preload("res://scripts/story/tea.gd")

const COPY_AT := 120.0
const COPY_AT_LANE := COPY_AT + 16.0
const TRAIN_MOVES := 58.0
const MAX_TIME := 720.0
const BOARD := ["full", "first", "pet", "blank"]
const ARCH := ["sikh", "hindu", "muslim", "quiet", "aunt", "back"]
const BOOK := ["human", "sikh", "name", "place", "empty"]
const HOME := ["first", "second", "third"]
const STEPS := ["arrive", "notice", "pump", "cup", "entrust", "pass", "door", "home", "watch", "tap", "book", "leave", "done"]
const RAIL := ["five", "four", "two", "found", "alone", "with_him"]

var watch := Homecoming.new()
var road := PassageTime.new()
var route := ""
var train_notes: Array[String] = []
var lost := 0
var step := "arrive"
var elapsed := 0.0
## -1 for plays which began directly in town on a previous version.
var arrival := -1.0
var opened_at := -1.0
## The moment she spoke to Masi in the lane or knocked on the third door.
var met_at := -1.0
var copied_early := false
var board := ""
var copied := ""
var first_board := ""
var water := false
## The child can pull her cuff down and up again. What Baldev saw while
## the cup passed through the open space is a separate, unalterable fact.
var cuff := ""
var wrist_seen := false
var address := true
var copied_address := false
var message := ""
var claim := ""
var overheard := false
var public_question := false
var doors: Array[String] = []
var answer := ""
var entry := ""
## l and r are actual stitch directions. Work on the hem may be left unfinished.
var hem := ""
var silk := ""
## When Kiran brought the other sister's directions, and to whom.
var found_bridge := -1.
var sent := ""
var paper := Rubbing.new()
var position: Array = []
var talked: Array[String] = []


func by_rail() -> bool:
	return route in ["alone", "with_him", "five", "four"]


func reached(what: String) -> bool:
	return STEPS.find(step) >= STEPS.find(what)


## On the road the station clock starts with the first arrival, even
## if the child is still out among the fields. Preserve an older save
## that began with all the family already at the awning.
func enter_town() -> void:
	if arrival >= 0.0:
		return
	arrival = road.time
	if not by_rail():
		advance(maxf(0.0,arrival-PassageTime.ARRIVE_WALKING))


func company_time() -> float:
	if arrival < 0.0:
		return Company.BOARD_AT
	return minf(arrival,PassageTime.ARRIVE_WALKING) + elapsed


func early() -> bool:
	return not by_rail() and company_time() < Company.BOARD_AT-4.6


func party_at_board() -> float:
	if arrival < 0.0:
		return 0.0
	if by_rail():
		return 18.0
	return maxf(0.0,Company.BOARD_AT - minf(arrival,PassageTime.ARRIVE_WALKING))


## The clock is in real playing seconds. Nothing happening while the game is
## paused or closed is charged to the child.
func advance(seconds: float) -> bool:
	if reached("watch"):
		return false
	elapsed = minf(MAX_TIME, elapsed + maxf(seconds, 0.0))
	if copied == "" and elapsed >= COPY_AT:
		copied_early = board.is_empty()
		copied = "blank" if copied_early else board
		copied_address = address
		return true
	return false


## A neighbour can point out a contradiction only if she actually knows
## the name. None of these statements changes the child's family or faith.
func name_known() -> bool:
	return copied == "full" or board == "full" or (by_rail() and road.offer == "known")


## These are Baldev's decisions about safety, never a verdict on faith.
func by_washing() -> bool:
	return claim in ["back","muslim","quiet"] or overheard or (wrist_seen and claim=="hindu")


func aunt_heard() -> bool:
	if elapsed<COPY_AT_LANE:
		return false
	# Her younger sister is already there to recognise the pet name.
	return copied=="full" or (copied=="pet" and route in ["two","found"])


func aunt_out() -> bool:
	if not aunt_heard() or reached("watch"):
		return false
	if met_at>=0.0:
		return met_at>=COPY_AT_LANE
	return not reached("home")


func separates() -> bool:
	return "separated" in talked and not by_rail()


func returns_at_night() -> bool:
	return Homecoming.relevant(route,separates())


func greeting() -> bool:
	return "found_masi" in talked and met_at>=0.0 and elapsed<met_at+Search.FACE_FOR


func where_is_masi() -> Vector3:
	if not aunt_out():
		return Search.INSIDE
	var time := elapsed
	if "found_masi" in talked and met_at>=0.0:
		time = maxf(met_at,time-Search.FACE_FOR)
	return Search.at(time-COPY_AT_LANE,met_at-COPY_AT_LANE)


func searching() -> bool:
	return met_at<0.0 and aunt_out() and Search.in_the_lane(elapsed-COPY_AT_LANE)


func record_claim(what: String) -> void:
	claim = what
	opened_at = elapsed
	if early() and not "separated" in talked:
		talked.append("separated")
	public_question = what != "back"
	overheard = name_known() and what in ["muslim", "hindu"]


func from_train(id: String, notes: Array[String], minutes: float) -> void:
	route = id
	train_notes.assign(notes)
	lost = clampi(int(minutes), 0, 100)


func to_save() -> Dictionary:
	var data: Dictionary = {"road":road.to_save(),"watch":watch.record(),"rubbing":paper.keep(),
		"sent":sent,"found_bridge":found_bridge}
	for field: String in ["route", "train_notes", "lost", "step", "elapsed", "arrival", "opened_at", "met_at", "copied_early", "board", "first_board", "copied", "copied_address",
			"water", "cuff", "wrist_seen", "address", "message", "claim", "overheard", "public_question", "doors", "answer", "entry", "hem", "silk", "position", "talked"]:
		data[field] = get(field)
	return data.duplicate(true)


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)


static func _choice(data: Dictionary, field: String, allowed: Array, fallback := "") -> String:
	var value: Variant = data.get(field)
	return value if value is String and value in allowed else fallback


static func _array(data: Dictionary, field: String, allowed: Array) -> Array[String]:
	var result: Array[String] = []
	var value: Variant = data.get(field)
	if value is Array:
		for item: Variant in value:
			if item is String and item in allowed and item not in result:
				result.append(item)
	return result


func from_save(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var data: Dictionary = value
	route = _choice(data, "route", RAIL + Text.ENDINGS.keys())
	if route == "":
		return false
	road = PassageTime.new()
	road.restore(data.get("road"),by_rail())
	train_notes = _array(data, "train_notes", MorningText.AFTER.keys())
	lost = clampi(int(data.lost), 0, 100) if _number(data.get("lost")) else 0
	step = _choice(data, "step", STEPS, "arrive")
	elapsed = clampf(float(data.elapsed), 0.0, MAX_TIME) if _number(data.get("elapsed")) else 0.0
	arrival = clampf(float(data.arrival),-1.0,3600.0) if _number(data.get("arrival")) else -1.0
	opened_at = clampf(float(data.opened_at),-1.0,elapsed) if _number(data.get("opened_at")) else -1.0
	met_at = clampf(float(data.met_at),0.0,elapsed) if _number(data.get("met_at")) and data.met_at>=0 and reached("door") else -1.0
	board = _choice(data, "board", BOARD, "blank" if reached("pump") else "")
	first_board = _choice(data, "first_board", BOARD, board)
	copied = _choice(data, "copied", BOARD)
	if copied != "":
		elapsed = maxf(COPY_AT, elapsed)
	elif elapsed >= COPY_AT:
		copied = "blank" if board == "" else board
	copied_early = copied == "blank" and (is_same(data.get("copied_early"),true) or board == "")
	for field: String in ["water", "address", "copied_address", "overheard", "public_question"]:
		if data.get(field) is bool:
			set(field, data[field])
	cuff = _choice(data, "cuff", ["up","down"])
	wrist_seen = is_same(data.get("wrist_seen"),true) and reached("cup")
	message = _choice(data, "message", ["stitch", "private", "refuse", "corner"])
	claim = _choice(data, "claim", ARCH)
	public_question = claim != "" and claim != "back"
	doors = _array(data, "doors", HOME)
	answer = _choice(data, "answer", Tea.CODE.keys())
	entry = _choice(data, "entry", BOOK)
	silk = _choice(data, "silk", Dyer.COLOURS) if reached("door") else ""
	hem = ""
	var thread: Variant = data.get("hem")
	if thread is String and thread.length()<=4 and thread.replace("l","").replace("r","").is_empty():
		hem = thread
	talked = _array(data, "talked", ["runner", "bell", "blue", "copy", "road", "station", "cloth", "story", "waited", "separated", "stitched", "sewing", "found_masi", "summoned", "missed_masi", "heard_masi", "wind", "dyer_gone",
		"salma","devki","bimla","by_the_bridge"])
	sent = _choice(data,"sent",["devki","bimla"])
	found_bridge = -1.
	var at: Variant = data.get("found_bridge")
	var from := "devki" if sent=="bimla" else "bimla"
	if sent!="" and from in talked and _number(at) and at>=.0 and at<=elapsed and at<154.0:
		found_bridge = at
	else:
		sent = ""
	watch = Homecoming.new()
	if returns_at_night() and reached("watch"):
		watch.restore(data.get("watch"),separates())
	elif step=="watch":
		step = "home"
	position = []
	var pt: Variant = data.get("position")
	if pt is Array and pt.size()==4 and pt.all(_number):
		var old: bool = absf(pt[0])<17 and pt[1]>=-32 and pt[1]<=11
		var south := not reached("home") and Footbridge.contains(Vector2(pt[0],pt[1]))
		# Both arches close during the September watch. In October the
		# third door is locked, too. A stale station or lane position
		# strands Kiran outside. Drop only her position, preserving the
		# clock and choices, so Crossing._place uses the yard.
		if step == "watch":
			old = old and pt[1] < -8.0 and absf(pt[0]) < 12.2
		if reached("tap"):
			old = old and absf(pt[0] - 6.0) < 4.0 and pt[1] < -22.0
		if old or south:
			position = pt.duplicate()
	paper = Rubbing.new()
	paper.restore(data.get("rubbing"),position,step)
	return true
