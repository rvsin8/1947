extends CharacterBody3D
## The child: eleven years old, seen from inside. Eyes 1.40 m above the ground, 0.90 m crouched.
## Walks and hurries; there is no jump.

const EyeFocus := preload("res://scripts/world/eye_focus.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")

## A foot came down.
signal stepped(hurrying: bool)

const STAND_EYE := 1.40
const CROUCH_EYE := 0.90
const WALK := 2.4
const HURRY := 3.6
const CREEP := 1.25
const RADIUS := 0.23
const FOV := 62.0

var camera: Camera3D
var can_move := false
var can_look := false
var crouching := false
var eye := STAND_EYE
var yaw := 0.0
var pitch := 0.0
## Set while sitting down: the eyes stay at this height and the feet still.
var seat_eye := 0.0
## When stretching across a bench the eyes follow the shoulders,
## while the feet and the saved position stay on this side.
var lean := Vector3.ZERO
## What carries the child along, for example a train; and where the child stands on it.
var vehicle: Node3D
var _on_board := Vector3.ZERO
var aisle := Rect2()
## A length of cotton checked by a hand. Only constrain a step away
## from the far end. Movement along the arc still tests collisions.
var tied_to := Vector2.ZERO
var reach := .0
var _previous_board := Vector3.ZERO
## 0..1: leaning in to listen narrows the view.
var attention := 0.0
## How fast the child is really moving, metres per second.
var pace := 0.0

# Where the eyes were at the last two physics steps. The view moves smoothly in between.
var _eyes_before := Vector3.ZERO
var _eyes_now := Vector3.ZERO
var _toggled := false
var _shape: CapsuleShape3D
var _body: CollisionShape3D
var _stride := 0.0
var _foot := 1.0
var _look_keys := Vector2.ZERO
var _turn_time := 0.0


func _init() -> void:
	collision_layer = 0
	collision_mask = Solid.WALKER
	floor_snap_length = 0.30
	floor_max_angle = deg_to_rad(50.0)
	_shape = CapsuleShape3D.new()
	_shape.radius = RADIUS
	_shape.height = STAND_EYE + 0.08
	_body = CollisionShape3D.new()
	_body.shape = _shape
	_body.position.y = _shape.height * 0.5
	add_child(_body)
	camera = Camera3D.new()
	camera.name = "Eyes"
	camera.fov = FOV
	camera.near = 0.05
	camera.far = 300.0
	camera.top_level = true
	add_child(camera)
	add_child(EyeFocus.new(camera))


## Puts the child somewhere, looking along `yaw_deg` and `pitch_deg`.
func place(at: Vector3, yaw_deg: float, pitch_deg := 0.0) -> void:
	position = at
	velocity = Vector3.ZERO
	yaw = deg_to_rad(yaw_deg)
	pitch = deg_to_rad(pitch_deg)
	seat_eye = 0.0
	lean = Vector3.ZERO
	vehicle = null
	aisle = Rect2()
	_toggled = false
	crouching = false
	eye = STAND_EYE
	_fit(1.0)
	_mark_eyes()
	_eyes_before = _eyes_now
	_aim()


## Six values in the same coordinates as place. The owner validates
## the walkable location against the particular chapter before use.
func snapshot() -> Array:
	return [position.x,position.y,position.z,rad_to_deg(yaw),rad_to_deg(pitch),crouching]


func return_to(at: Array) -> void:
	place(Vector3(at[0],at[1],at[2]),at[3],at[4])
	if is_same(at[5],true):
		keep_low()


## A child hidden behind the washing stays low on Continue.
func keep_low() -> void:
	_toggled = true
	crouching = true
	_fit(1.0)
	_mark_eyes()
	_eyes_before = _eyes_now
	_aim()


## From now on the child stands still on something that moves.
func ride(on: Node3D) -> void:
	vehicle = on
	_on_board = position - on.global_position
	_previous_board = _on_board
	seat_eye = STAND_EYE


func eyes() -> Vector3:
	return global_position + Vector3(0, eye, 0)


## The points by which others may see the child: head and chest.
func visible_points() -> Array[Vector3]:
	return [eyes(), global_position + Vector3(0, eye * 0.62, 0)]


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func _unhandled_input(event: InputEvent) -> void:
	if not can_look:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(event.relative)
	elif event.is_action_pressed("crouch_toggle") and can_move:
		_toggled = not _toggled


## Turns the view as a mouse does that has moved this far.
func turn(way: Vector2) -> void:
	if can_look:
		_turn(way * 0.0025 * Settings.mouse_speed)


func _turn(by: Vector2) -> void:
	yaw = wrapf(yaw - by.x, -PI, PI)
	pitch = clampf(pitch - by.y * (-1.0 if Settings.invert_look else 1.0), -1.35, 1.35)


func _physics_process(delta: float) -> void:
	# A tap fine-tunes the aim. A held key turns quickly enough for a walk.
	# Release immediately, including when the cloth or an answer opens.
	var keys := Input.get_vector("look_left", "look_right", "look_up", "look_down") if can_look else Vector2.ZERO
	if keys != _look_keys:
		_turn_time = 0.0
		_look_keys = keys
	if can_look:
		if keys != Vector2.ZERO:
			_turn_time += delta
			var speed := lerpf(0.58, 2.25, smoothstep(0.09, 0.40, _turn_time))
			_turn(keys * delta * speed * Settings.mouse_speed)
		else:
			var stick := Controls.look_stick()
			if stick != Vector2.ZERO:
				_turn(stick * delta * 2.4 * Settings.mouse_speed)
	var wish := Vector2.ZERO
	if can_move and (seat_eye <= 0.0 or aisle.has_area()):
		wish = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var low := Input.is_action_pressed("crouch") or _toggled
		if seat_eye <= 0.0 and low != crouching and (low or _headroom()):
			crouching = low
	elif seat_eye <= 0.0 and not can_move and not _toggled and crouching and _headroom() and not Input.is_action_pressed("crouch"):
		crouching = false
	var top := CREEP if crouching else (HURRY if Input.is_action_pressed("hurry") else WALK)
	var way := Basis(Vector3.UP, yaw) * Vector3(wish.x, 0, wish.y) * top
	var grip := 1.0 - exp(-delta * 12.0)
	velocity.x = lerpf(velocity.x, way.x, grip)
	velocity.z = lerpf(velocity.z, way.z, grip)
	velocity.y = velocity.y - 9.8 * delta if not is_on_floor() else -0.4
	if seat_eye > 0.0:
		velocity = Vector3.ZERO
		pace = 0.0
		if vehicle != null:
			_previous_board = _on_board
			if aisle.has_area():
				_on_board.x = clampf(_on_board.x + way.x * 0.68 * delta, aisle.position.x, aisle.end.x)
				_on_board.z = clampf(_on_board.z + way.z * 0.68 * delta, aisle.position.y, aisle.end.y)
				pace = _previous_board.distance_to(_on_board) / delta
			position = vehicle.global_position + _on_board
	else:
		var from := position
		if reach>.0 and delta>0.:
			var along := Vector2(position.x,position.z)-tied_to
			var wish_at := along+Vector2(velocity.x,velocity.z)*delta
			var limit := maxf(reach,along.length())
			if wish_at.length()>limit:
				var stopped := (wish_at.limit_length(limit)-along)/delta
				velocity.x = stopped.x
				velocity.z = stopped.y
		move_and_slide()
		pace = Vector2(position.x - from.x, position.z - from.z).length() / delta
	_step(delta)
	_fit(delta)
	_eyes_before = _eyes_now
	_mark_eyes()


func _process(_delta: float) -> void:
	_aim()


func _step(delta: float) -> void:
	if pace < 0.25 or (not is_on_floor() and vehicle == null):
		return
	var before := _stride
	_stride += pace * delta / (0.62 if pace > 2.9 else 0.52)
	if floorf(before) != floorf(_stride):
		_foot = -_foot
		if not crouching:
			stepped.emit(pace > 2.9)


func _headroom() -> bool:
	if not is_inside_tree():
		return true
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.8, 0), global_position + Vector3(0, STAND_EYE + 0.12, 0), Solid.Layer.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _fit(delta: float) -> void:
	var want := seat_eye if seat_eye > 0.0 else (CROUCH_EYE if crouching else STAND_EYE)
	eye = lerpf(eye, want, 1.0 - exp(-delta * 10.0)) if delta < 1.0 else want
	var tall := (CROUCH_EYE if crouching else STAND_EYE) + 0.08
	if not is_equal_approx(_shape.height, tall):
		_shape.height = tall
		_body.position.y = tall * 0.5


func _mark_eyes() -> void:
	var bob := 0.0 if Settings.steady_view else clampf(pace / WALK, 0.0, 1.3) * sin(_stride * TAU) * 0.014
	_eyes_now = position + Vector3(0, eye + bob, 0)


func _aim() -> void:
	if vehicle != null:
		var shake := 0.0 if Settings.steady_view else 0.006 * sin(vehicle.position.x * 1.7) + 0.003 * sin(vehicle.position.x * 4.3)
		var offset := _previous_board.lerp(_on_board, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
		camera.position = vehicle.global_position + offset + Vector3(0, eye + shake, 0)
	else:
		camera.position = _eyes_before.lerp(_eyes_now, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)) + lean
	camera.rotation = Vector3(pitch, yaw, 0)
	camera.fov = Settings.view_angle - 9.0 * attention
