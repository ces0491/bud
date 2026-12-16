class_name CameraRig
extends Node3D
## Smooth third-person orbit camera. Follows `target`, glides over when the
## target changes, and orbits with the right stick, Q/E/R/F, right-mouse drag
## or a touch drag on the right side of the screen. A spring arm finds how
## far back the camera can sit without a wall in the way: the camera moves in
## at once, so it never looks through a wall, and eases back out.
##
## When something solid blocks the view from the angle the player chose, the
## camera looks for a clear angle nearby and eases to it: lower, to follow the
## player under a beam or roof, or higher, to look over a wall behind them.
## If no angle is clear, as in a tunnel, the spring arm pulls it in instead.
## Once the chosen angle is clear again, it eases back.
##
## shake() jolts the view for a punch or a slam landing.

@export var target: Node3D
@export var distance := 7.5
@export var focus_height := 1.0
@export var pitch_degrees := -22.0
@export var min_pitch_degrees := -65.0
@export var max_pitch_degrees := 5.0
@export var stick_speed := 2.6
@export var drag_sensitivity := 0.006
@export var follow_speed := 8.0
@export var vertical_follow_speed := 4.0
## How fast the camera eases back out once a wall stops blocking it.
@export var pull_out_speed := 2.5
## Look for a clear angle when the view is blocked.
@export var auto_angle := true
## How far apart the angles it tries are, and how fast it turns to one.
@export var auto_angle_step_degrees := 4.0
@export var auto_angle_speed := 5.0

## The chosen angle has to stay clear this long before the camera turns back,
## so it doesn't flick between the two at the edge of a beam.
const CLEAR_HOLD := 0.3
## An angle counts as clear when the camera fits this much of its distance.
const CLEAR_ROOM := 0.97
## How many angles it tries each way.
const SEARCH_STEPS := 12
## A full shake moves the view this far (metres) and dies away in 1/decay
## seconds.
const SHAKE_SIZE := 0.12
const SHAKE_DECAY := 4.0

var yaw := 0.0
var pitch := 0.0
var camera: Camera3D
var _spring: SpringArm3D
var _focus := Vector3.ZERO
var _length := 0.0
## The angle added to the player's pitch to see past something, and the one
## it's easing toward (radians).
var _auto := 0.0
var _auto_target := 0.0
var _clear_for := 0.0
var _search_wait := 0.0
var _probe: SphereShape3D
var _shake := 0.0
var _shake_time := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pitch = deg_to_rad(pitch_degrees)
	_spring = SpringArm3D.new()
	_spring.spring_length = distance
	_spring.collision_mask = 1
	_spring.margin = 0.2
	var shape := SphereShape3D.new()
	shape.radius = 0.25
	_spring.shape = shape
	_probe = shape
	add_child(_spring)
	# The camera hangs off the rig, not the arm, so its distance can be
	# smoothed. The arm only measures.
	_length = distance
	camera = Camera3D.new()
	camera.fov = 60.0
	camera.position = Vector3(0, 0, _length)
	add_child(camera)
	camera.make_current()
	snap_to_target()


func snap_to_target() -> void:
	if target != null:
		_focus = target.global_position + Vector3.UP * focus_height
	global_position = _focus
	_auto = 0.0
	_auto_target = 0.0


## Jolts the view; `amount` runs from 0 (nothing) to 1 (a full shake).
func shake(amount: float) -> void:
	_shake = maxf(_shake, clampf(amount, 0.0, 1.0))


## Shakes the view if the camera showing `from` hangs off a CameraRig.
static func shake_view(from: Node, amount: float) -> void:
	var cam := from.get_viewport().get_camera_3d()
	if cam != null and cam.get_parent() is CameraRig:
		(cam.get_parent() as CameraRig).shake(amount)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_orbit(drag.relative)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_orbit(motion.relative)


func _orbit(relative: Vector2) -> void:
	yaw -= relative.x * drag_sensitivity
	pitch = clampf(pitch - relative.y * drag_sensitivity,
			deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))


func _process(delta: float) -> void:
	var stick := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	yaw -= stick.x * stick_speed * delta
	pitch = clampf(pitch - stick.y * stick_speed * 0.6 * delta,
			deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))

	if target != null:
		var desired := target.get_global_transform_interpolated().origin + Vector3.UP * focus_height
		var k := 1.0 - exp(-follow_speed * delta)
		var kv := 1.0 - exp(-vertical_follow_speed * delta)
		_focus.x = lerpf(_focus.x, desired.x, k)
		_focus.z = lerpf(_focus.z, desired.z, k)
		_focus.y = lerpf(_focus.y, desired.y, kv)
	global_position = _focus
	_auto = lerpf(_auto, _auto_target, 1.0 - exp(-auto_angle_speed * delta))
	rotation = Vector3(clampf(pitch + _auto, deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees)), yaw, 0.0)

	var room := _spring.get_hit_length()
	if room < _length:
		_length = room
	else:
		_length = lerpf(_length, room, 1.0 - exp(-pull_out_speed * delta))
	camera.position = Vector3(0, 0, _length)

	# Shake as the sum of two sines on each axis, so it judders without
	# repeating, and fades with the square of what's left.
	if _shake > 0.0:
		_shake_time += delta
		_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)
		var size := _shake * _shake * SHAKE_SIZE
		camera.h_offset = size * (sin(_shake_time * 71.0) + 0.5 * sin(_shake_time * 113.0))
		camera.v_offset = size * (sin(_shake_time * 83.0 + 1.3) + 0.5 * sin(_shake_time * 127.0))
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _physics_process(delta: float) -> void:
	if not auto_angle or target == null:
		return
	_search_wait = maxf(_search_wait - delta, 0.0)
	var space := get_world_3d().direct_space_state
	if _clear(space, pitch):
		# Turn back once the chosen angle has stayed clear for a moment, and
		# only if nothing lies across the way back.
		_clear_for += delta
		if _clear_for >= CLEAR_HOLD and _arc_clear(space, pitch + _auto, pitch):
			_auto_target = 0.0
		return
	_clear_for = 0.0
	if _auto_target != 0.0 and _clear(space, pitch + _auto_target):
		return
	if _search_wait > 0.0:
		return
	var found := _search(space)
	if is_nan(found):
		# Nothing clear, as in a tunnel: the spring arm pulls in. Look again
		# shortly rather than every tick.
		_search_wait = 0.25
		_auto_target = 0.0
	else:
		_auto_target = found


func _clear(space: PhysicsDirectSpaceState3D, p: float) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform = Transform3D(Basis(), _focus)
	query.motion = Basis.from_euler(Vector3(p, yaw, 0.0)) * Vector3.BACK * distance
	query.collision_mask = _spring.collision_mask
	return space.cast_motion(query)[0] >= CLEAR_ROOM


func _arc_clear(space: PhysicsDirectSpaceState3D, from: float, to: float) -> bool:
	var steps := ceili(absf(to - from) / deg_to_rad(auto_angle_step_degrees))
	for i in range(1, steps):
		if not _clear(space, lerpf(from, to, float(i) / steps)):
			return false
	return true


## The smallest clear change of pitch, trying lower (under a beam) before
## higher (over a wall) at each size. Once the camera has gone one way it
## looks on that side first, so as the player walks on it follows them under
## or over the obstacle instead of swinging back through it. NAN if no angle
## within range is clear.
func _search(space: PhysicsDirectSpaceState3D) -> float:
	var side := signf(_auto_target)
	if side != 0.0:
		var found := _search_side(space, side)
		return found if not is_nan(found) else _search_side(space, -side)
	var step := deg_to_rad(auto_angle_step_degrees)
	for i in range(1, SEARCH_STEPS + 1):
		for way: float in [1.0, -1.0]:
			if _try(space, way * step * i):
				return way * step * i
	return NAN


func _search_side(space: PhysicsDirectSpaceState3D, way: float) -> float:
	var step := deg_to_rad(auto_angle_step_degrees)
	for i in range(1, SEARCH_STEPS + 1):
		if _try(space, way * step * i):
			return way * step * i
	return NAN


## Whether pitch offset `offset` is within the limits and clear.
func _try(space: PhysicsDirectSpaceState3D, offset: float) -> bool:
	var p := pitch + offset
	return p >= deg_to_rad(min_pitch_degrees) and p <= deg_to_rad(max_pitch_degrees) and _clear(space, p)
