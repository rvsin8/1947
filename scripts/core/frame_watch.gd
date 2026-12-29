extends Node
## Measure only submitted frames. A player's explicit choice always wins.

const Controls := preload("res://scripts/core/controls.gd")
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
var _fast := 0.0
var _over_budget := 0.0
var _ceiling := Settings.CANVAS_WIDTHS.size() - 1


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
		_fast = 0.0
		_over_budget = 0.0
		return
	# The browser still polls input while its previous GPU fence is pending.
	# Those updates never reach the screen.
	if RenderingServer.render_loop_enabled:
		_pictures += 1
	var seconds := (now - _since) / 1e6
	if seconds < 1.0:
		return
	if Controls.in_browser and not Controls.hand_held() and fit_canvas(seconds, _pictures, get_window().size):
		Settings.apply_render_scale(get_window())
	elif weigh(seconds, _pictures):
		Settings.go_lighter()
		Settings.apply(get_window())
		Settings.save_all()
		made_lighter.emit()
	_since = now
	_pictures = 0


## On fast desktops take the picture up one step at a time. Fall back
## promptly and never retry a failed size in the same play session.
func fit_canvas(seconds: float, pictures: int, size: Vector2i) -> bool:
	if Settings.picture_chosen or Settings.extra > 0 or _settling > 0.0:
		return false
	var fps := pictures / seconds
	var can_gain := Settings.web_detail < _ceiling and maxi(size.x, size.y) > Settings.CANVAS_WIDTHS[Settings.web_detail]
	_fast = _fast + seconds if can_gain and fps >= 46.0 else 0.0
	_over_budget = _over_budget + seconds if Settings.web_detail > 0 and fps < 29.0 else 0.0
	if _over_budget >= 2.0:
		Settings.web_detail -= 1
		_ceiling = Settings.web_detail
	elif _fast >= 3.0:
		Settings.web_detail += 1
	else:
		return false
	_fast = 0.0
	_over_budget = 0.0
	_slow = 0.0
	_settling = 1.0
	return true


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
