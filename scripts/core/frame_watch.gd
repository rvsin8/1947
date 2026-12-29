extends Node
## Takes the picture down a step if this computer cannot keep up with it. Not once the player has
## chosen a picture.

const Settings := preload("res://scripts/core/settings.gd")

signal made_lighter

## Fewer pictures a second than this are too few, if it goes on for so many seconds.
const TOO_FEW := 26.0
const PATIENCE := 5.0
## The first seconds after a change do not count: the computer is still settling in.
const SETTLING := 3.0
## A gap this long is not a slow picture: the game was stopped, or its window was held. Nor does it
## count what the system leaves to a window in the background.
const STOPPED := 2.0

var _settling := SETTLING
var _slow := 0.0
var _last := 0
var _since := 0
var _pictures := 0


func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("movie"):
		return
	var now := Time.get_ticks_usec()
	var stopped := _last == 0 or now - _last > STOPPED * 1e6 or get_viewport().disable_3d or not get_window().has_focus()
	_last = now
	if stopped:
		_since = now
		_pictures = 0
		_slow = 0.0
		return
	# The browser still polls input while its previous GPU fence is pending.
	# Those updates never reach the screen.
	if RenderingServer.render_loop_enabled:
		_pictures += 1
	var seconds := (now - _since) / 1e6
	if seconds < 1.0:
		return
	if weigh(seconds, _pictures):
		Settings.go_lighter()
		Settings.apply(get_window())
		Settings.save_all()
		made_lighter.emit()
	_since = now
	_pictures = 0


## One more measurement. True if it is time for a lighter picture.
func weigh(seconds: float, pictures: int) -> bool:
	if not Settings.can_go_lighter():
		return false
	if _settling > 0.0:
		_settling -= seconds
		return false
	_slow = _slow + seconds if pictures / seconds < TOO_FEW else 0.0
	if _slow < PATIENCE:
		return false
	_slow = 0.0
	_settling = SETTLING
	return true
