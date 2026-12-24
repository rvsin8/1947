extends RefCounted
## The handkerchief: four corners, each of which holds one knot. Mother's coins fill one corner until
## the shopping is paid for. What is knotted stays; what is only kept in mind is gone by August.

const Facts := preload("res://scripts/story/facts.gd")

signal changed

const CORNERS := 4
const COINS := "coins"
const EMPTY := ""

## What each corner holds: "", "coins" or the id of a fact.
var corners: Array[String] = [EMPTY, EMPTY, EMPTY, EMPTY]
## Everything heard and still remembered: id -> {"parts": bits, "month": where it was heard}.
var heard: Dictionary = {}
## Everything ever heard, for the last pages: id -> bits.
var ever: Dictionary = {}


## Takes in one part of a fact. Returns true if it was new.
func hear(id: String, part: int, month: String) -> bool:
	if not Facts.has(id):
		return false
	ever[id] = int(ever.get(id, 0)) | part
	var now: Dictionary = heard.get(id, {"parts": 0, "month": month})
	var before: int = now["parts"]
	var renewed: bool = now["month"] != month and part == Facts.Part.TIME
	now["parts"] = before | part
	if renewed or before == 0:
		now["month"] = month
	heard[id] = now
	if now["parts"] != before or renewed:
		# What was heard last comes last.
		heard.erase(id)
		heard[id] = now
		changed.emit()
		return true
	return false


func parts(id: String) -> int:
	return int(heard[id]["parts"]) if heard.has(id) else 0


func month(id: String) -> String:
	return heard[id]["month"] if heard.has(id) else Facts.JULY


func knows(id: String, wanted: int) -> bool:
	return parts(id) & wanted == wanted


func corner_of(id: String) -> int:
	return corners.find(id)


func is_tied(id: String) -> bool:
	return id != EMPTY and corner_of(id) >= 0


## Heard, but in no knot.
func loose() -> Array[String]:
	var out: Array[String] = []
	for id: String in heard:
		if not is_tied(id):
			out.append(id)
	return out


func tied() -> Array[String]:
	var out: Array[String] = []
	for c in corners:
		if c != EMPTY and c != COINS:
			out.append(c)
	return out


func free_corner() -> int:
	return corners.find(EMPTY)


## Ties a fact into a free corner; without `corner`, into the first. False if it cannot be done.
func tie(id: String, corner := -1) -> bool:
	if not heard.has(id) or is_tied(id):
		return false
	if corner < 0:
		corner = free_corner()
	if corner < 0 or corner >= CORNERS or corners[corner] != EMPTY:
		return false
	corners[corner] = id
	changed.emit()
	return true


## Opens a corner. What was in it stays in mind. The coins cannot be let go of this way.
func untie(corner: int) -> bool:
	if corner < 0 or corner >= CORNERS or corners[corner] in [EMPTY, COINS]:
		return false
	corners[corner] = EMPTY
	changed.emit()
	return true


func put_coins(corner := 0) -> void:
	corners[corner] = COINS
	changed.emit()


func spend_coins() -> void:
	var at := corners.find(COINS)
	if at >= 0:
		corners[at] = EMPTY
		changed.emit()


## Weeks pass: only what is knotted is left.
func let_time_pass() -> void:
	for id: String in heard.keys():
		if not is_tied(id):
			heard.erase(id)
	changed.emit()


func to_save() -> Dictionary:
	return {"corners": corners.duplicate(), "heard": heard.duplicate(true), "ever": ever.duplicate()}


## Reads saved knots back, dropping anything that makes no sense. False if nothing could be used.
func from_save(data: Variant) -> bool:
	if not (data is Dictionary) or not (data.get("corners") is Array) or not (data.get("heard") is Dictionary):
		return false
	heard.clear()
	ever.clear()
	for id: Variant in data["heard"]:
		var item: Variant = data["heard"][id]
		if id is String and Facts.has(id) and item is Dictionary:
			var bits: Variant = item.get("parts", 0)
			var when: Variant = item.get("month", Facts.JULY)
			if (bits is float or bits is int) and int(bits) & Facts.ALL:
				heard[id] = {"parts": int(bits) & Facts.ALL, "month": Facts.AUGUST if when is String and when == Facts.AUGUST else Facts.JULY}
	var was: Variant = data.get("ever", {})
	if was is Dictionary:
		for id: Variant in was:
			if id is String and Facts.has(id) and (was[id] is float or was[id] is int):
				ever[id] = int(was[id]) & Facts.ALL
	for id: String in heard:
		ever[id] = int(ever.get(id, 0)) | int(heard[id]["parts"])
	var saved: Array = data["corners"]
	for i in CORNERS:
		corners[i] = EMPTY
		var c: Variant = saved[i] if i < saved.size() else EMPTY
		if c is String and (c == COINS or heard.has(c)) and corners.find(c) < 0:
			corners[i] = c
	changed.emit()
	return true
