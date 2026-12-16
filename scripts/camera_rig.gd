class_name CameraRig
extends Node3D
## Smooth third-person orbit camera. Follows `target`, glides over when the
## target changes, and orbits with the right stick, Q/E/R/F, right-mouse drag
## or a touch drag on the right side of the screen. A spring arm finds how
## far back the camera can sit without a wall in the way: the camera moves in
## at once, so it never looks through a wall, and eases back out.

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

var yaw := 0.0
var pitch := 0.0
var camera: Camera3D
var _spring: SpringArm3D
var _focus := Vector3.ZERO
var _length := 0.0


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
	rotation = Vector3(pitch, yaw, 0.0)

	var room := _spring.get_hit_length()
	if room < _length:
		_length = room
	else:
		_length = lerpf(_length, room, 1.0 - exp(-pull_out_speed * delta))
	camera.position = Vector3(0, 0, _length)
