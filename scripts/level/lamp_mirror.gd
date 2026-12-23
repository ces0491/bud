@tool
class_name LampMirror
extends StaticBody3D
## A hall-of-mirrors glass on a swivel stand. Bud's lamp beam bounces off
## its face (local +Z); the back is painted board. Raff's punch turns it by
## `turn_step` degrees, clockwise seen from above, so a puzzle is about
## punching mirrors round until the beam reaches a sensor. With `fixed` it
## doesn't turn.
## The node's origin is the foot of the stand.

@export var turn_step := 45.0
@export var fixed := false
@export var frame_color := Palette.NEON_PINK:
	set(value):
		frame_color = value
		_queue_rebuild()

const WIDTH := 1.3
const HEIGHT := 1.9
const BOTTOM := 0.25
const TURN_TIME := 0.28

## Pieces Raff's punch looks for.
var punch_radius := 1.2

var _generated: Array[Node] = []
var _pending := false
var _swivel: Node3D
var _turning := false
var _hint_cooldown := 0.0


func _enter_tree() -> void:
	add_to_group("mirrors")
	add_to_group("punchable")


func _ready() -> void:
	_rebuild()


func _physics_process(delta: float) -> void:
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)


func is_reflecting() -> bool:
	return not _turning


func mirror_normal() -> Vector3:
	var n := global_basis.z
	n.y = 0.0
	return n.normalized()


func mirror_point() -> Vector3:
	return global_position + Vector3.UP * (BOTTOM + HEIGHT * 0.5)


func punch_target() -> Vector3:
	return global_position + Vector3.UP * 1.0


func punched(_by: Node3D) -> void:
	if fixed:
		Sfx.play_at("clank", punch_target(), 20.0, 1.6)
		if _hint_cooldown <= 0.0:
			_hint_cooldown = 4.0
			get_tree().call_group("hud", "show_hint", "That one's bolted down.", 2.5)
		return
	if _turning:
		return
	_turning = true
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:y", rotation.y - deg_to_rad(turn_step), TURN_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _turning = false)
	Sfx.play_at("clank", punch_target(), 20.0, 1.2)
	Fx.sparkle(self, mirror_point() + mirror_normal() * 0.1, Color(0.9, 1.0, 1.0), 10)


func _queue_rebuild() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_pending = false
	for n in _generated:
		if is_instance_valid(n):
			n.queue_free()
	_generated.clear()
	var wood := Toon.make(Palette.WOOD_DARK)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var paint := Toon.make(frame_color)
	var glass := Toon.make(Color(0.75, 0.88, 0.95), 0.3, 0.9, 1.0)
	glass.set_shader_parameter("gloss", 90.0)
	var mid := BOTTOM + HEIGHT * 0.5
	# Stand: a round iron foot and a post up the back.
	_add(Toon.rounded_cylinder(0.45, 0.1, 0.03), Toon.world_metal(Palette.IRON), Vector3(0, 0.05, 0))
	_add(Toon.cylinder(0.05, 0.06, BOTTOM + 0.1), brass, Vector3(0, (BOTTOM + 0.1) * 0.5, 0))
	# Frame, painted, with a bulb at each corner and a crest on top.
	_add(Toon.rounded_box(Vector3(WIDTH + 0.2, HEIGHT + 0.2, 0.12), 0.05, 3), paint, Vector3(0, mid, -0.02))
	_add(Toon.box(Vector3(WIDTH + 0.16, HEIGHT + 0.16, 0.04)), wood, Vector3(0, mid, -0.1))
	_add(Toon.box(Vector3(WIDTH, HEIGHT, 0.02)), glass, Vector3(0, mid, 0.05))
	var streak := _add(Toon.box(Vector3(0.1, HEIGHT * 0.7, 0.01)), Toon.glow(Color(1, 1, 1), 0.3), Vector3(-0.3, mid + 0.1, 0.065))
	streak.rotation.z = 0.35
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var bulb := _add(Toon.sphere(0.06), Toon.glow(Palette.BULB), Vector3(x * (WIDTH * 0.5 + 0.06), mid + y * (HEIGHT * 0.5 + 0.06), 0.07))
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(Toon.star(0.16, 0.07, 0.05), brass, Vector3(0, BOTTOM + HEIGHT + 0.22, 0.0))
	# A brass arrow on the foot shows which way it faces.
	_add(Toon.box(Vector3(0.08, 0.02, 0.3)), brass, Vector3(0, 0.11, 0.25))
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH + 0.2, HEIGHT + 0.2, 0.16)
	cs.shape = shape
	cs.position = Vector3(0, mid, -0.02)
	add_child(cs)
	_generated.append(cs)
	var foot := CollisionShape3D.new()
	var foot_shape := CylinderShape3D.new()
	foot_shape.radius = 0.45
	foot_shape.height = 0.1
	foot.shape = foot_shape
	foot.position.y = 0.05
	add_child(foot)
	_generated.append(foot)


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	add_child(m)
	_generated.append(m)
	return m
