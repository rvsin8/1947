extends SceneTree
## All tests, without a window:
##   godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd
## or only some of them:
##   godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd -- words knots july
## With `--rendering-method gl_compatibility` as well, the world is put together as browsers get it.
## `--fixed-fps 60` lets minutes of the story pass in seconds. The tests keep their own files and never
## touch the story or the settings of whoever runs them. The exit code is 1 if anything failed.

const CHECKS := "res://tests/checks.gd"
## A group that goes on for longer than this, or after a script error for longer than that, in steps
## of the game's clock, has got stuck.
const TOO_LONG := 40 * 60 * 60
const AFTER_ERROR := 90 * 60

var passed := 0
var failed: Array[String] = []
## Everything the engine complained about, whether or not a test asked.
var complaints := Complaints.new()

var _group := ""
var _steps := 0
var _steps_since_error := 0
var _last_frame := 0
var _headless := false


## Listens to the engine's errors, script errors included. Warnings are left out.
class Complaints extends Logger:
	var broken := false
	var _found: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == ERROR_TYPE_WARNING:
			return
		_lock.lock()
		broken = broken or kind == ERROR_TYPE_SCRIPT
		_found.append("%s (%s, %s:%d)" % [rationale if rationale != "" else code, function, file, line])
		_lock.unlock()

	func take() -> Array[String]:
		_lock.lock()
		var out := _found.duplicate()
		_found.clear()
		_lock.unlock()
		return out


func _initialize() -> void:
	_headless = DisplayServer.get_name()=="headless"
	OS.add_logger(complaints)
	process_frame.connect(_watch)
	_run()


## A script error can cut a test short without a word. Then the run ends here instead of waiting forever.
func _watch() -> void:
	# With rendering disabled the main thread can advance thousands of
	# physics frames a second, filling Jolt's worker queue even with a
	# single body. Allow workers to return jobs between those bursts.
	# This neither changes the fixed timestep nor delays the shipped game.
	if _headless:
		var left := 760-(Time.get_ticks_usec()-_last_frame)
		if left>0:
			OS.delay_usec(left)
		_last_frame = Time.get_ticks_usec()
	_steps += 1
	_steps_since_error = _steps_since_error + 1 if complaints.broken else 0
	# The unskipped July replay now includes two extra lines while hiding.
	var limit := TOO_LONG + (10 * 60 if _group == "july" else 0)
	if _steps < limit and _steps_since_error < AFTER_ERROR:
		return
	for words in complaints.take():
		check(false, "the engine reported: " + words)
	check(false, "this group got stuck")
	_report()


## A dependency can fail to compile while Godot still returns a script
## object for its caller. Never discard errors on the way into a group.
func _engine_errors() -> bool:
	var notes := complaints.take()
	for words in notes:
		check(false,"the engine reported: "+words)
	return not notes.is_empty()


func _run() -> void:
	await process_frame
	var script := load(CHECKS) as GDScript
	if _engine_errors() or script == null or not script.can_instantiate():
		check(false, "%s cannot be read by the engine" % CHECKS)
		_report()
		return
	var checks: RefCounted = script.new(self)
	if _engine_errors() or checks==null:
		check(false,"could not initialise the test groups")
		_report()
		return
	var wanted := OS.get_cmdline_user_args()
	for name in wanted:
		if not name in checks.GROUPS:
			print("There is no test group “%s”. There are: %s" % [name, ", ".join(checks.GROUPS)])
			quit(2)
			return
	for name: String in checks.GROUPS:
		if not wanted.is_empty() and not name in wanted:
			continue
		_group = name
		_steps = 0
		complaints.broken = false
		var began := Time.get_ticks_msec()
		var before := failed.size()
		if _engine_errors():
			_report()
			return
		print("== ", name)
		await checks.call(name)
		await checks.end_game()
		_engine_errors()
		print("   %s, %.1f s" % ["fine" if failed.size() == before else "%d FAILED" % (failed.size() - before), (Time.get_ticks_msec() - began) / 1000.0])
	# AudioServer frees retired players after the next few real mix cycles.
	# Fixed-fps tests may finish hundreds of frames in a single audio buffer.
	OS.delay_msec(145)
	for i in 4:
		await process_frame
	_report()


func _report() -> void:
	_engine_errors()
	process_frame.disconnect(_watch)
	print("\n%d checks passed, %d failed" % [passed, failed.size()])
	for f in failed:
		print("  FAILED ", f)
	OS.remove_logger(complaints)
	quit(0 if failed.is_empty() else 1)


func check(ok: bool, what: String) -> bool:
	if ok:
		passed += 1
	else:
		failed.append("[%s] %s" % [_group, what])
		print("   FAILED: ", what)
	return ok


func same(is_now: Variant, should: Variant, what: String) -> bool:
	return check(is_now == should, "%s: is %s, should be %s" % [what, is_now, should])


func near(is_now: float, should: float, by: float, what: String) -> bool:
	return check(absf(is_now - should) <= by, "%s: is %.3f, should be %.3f ± %.3f" % [what, is_now, should, by])


func note(words: String) -> void:
	print("   ", words)
