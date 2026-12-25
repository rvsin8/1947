extends RefCounted
## The time of day in the quarter. It goes on by itself, whatever the child does: the train, the family
## and everybody else go by it. It stands still only while the game is paused.

## Half past, or the full hour: the station clock strikes.
signal struck(minute: int)
## A minute has gone by.
signal passed(minute: int)

## Seconds to a minute of the day.
const PACE := 8.0

## Minutes after midnight.
var minute := 0.0
var pace := PACE
## How many times faster than usual everything goes while the child is lost in something.
var rush := 1.0
var going := false


## Lets `delta` seconds pass. Returns how long that was for people on their way, in seconds of an
## unhurried day: more than `delta` while the child does not notice the time.
func advance(delta: float) -> float:
	if not going:
		return 0.0
	var before := int(minute)
	minute += delta * rush / pace
	for m in range(before + 1, int(minute) + 1):
		passed.emit(m)
		if m % 30 == 0:
			struck.emit(m)
	return delta * rush


func set_to(new_minute: float) -> void:
	minute = new_minute
	rush = 1.0
	pace = PACE


## How often the clock strikes: once at half past, the hour's number at the full hour.
static func strokes(at: int) -> int:
	return 1 if at % 60 != 0 else posmod(at / 60 - 1, 12) + 1


const NUMBERS: Array[String] = ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
		"thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]


## The time as people say it: "twenty to nine", "a quarter past eight", "half past seven".
static func words(at: float) -> String:
	var m := posmod(int(at), 60)
	var hour := posmod(int(at) / 60, 12)
	if m == 0:
		return "%s o'clock" % NUMBERS[hour]
	if m == 30:
		return "half past " + NUMBERS[hour]
	var past := m < 30
	var n := m if past else 60 - m
	var side := "past " + NUMBERS[hour] if past else "to " + NUMBERS[hour % 12 + 1]
	if n == 15:
		return "a quarter " + side
	var number: String = NUMBERS[n] if n <= 20 else "twenty-" + NUMBERS[n - 20]
	return "%s %s%s" % [number, "" if n % 5 == 0 else ("minute " if n == 1 else "minutes "), side]
