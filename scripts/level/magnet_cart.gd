@tool
class_name MagnetCart
extends Platform
## An iron cart on a rail. Bud's magnet pulls it along the rail toward him
## while he holds the ability button, and it stops short of running him
## over. Riders are carried (attach to an AnimatableBody3D, as with the
## moving platform). It stays where it's left unless `returns` is set, when
## it rolls back to the start once let go.
##
## `rail` runs from where the cart starts to the far end of the track, in
## the parent's space like the moving platform's offset; `start_at` is how
## far along it starts, 0 to 1.
## The node's origin is the centre of the cart, as for any Platform.

@export var rail := Vector3(6, 0, 0)
@export_range(0.0, 1.0) var start_at := 0.0
@export var pull_speed := 3.5
@export var returns := false
@export var return_speed := 1.2

const MAGNET_COLOR := Palette.NEON_PINK

## How far along the rail the cart is, 0 to 1.
var along := 0.0

var _start := Vector3.ZERO
var _pulled := false
var _speed := 0.0
var _rail_node: Node3D
var _glow: StandardMaterial3D
var _hint_cooldown := 0.0


func _enter_tree() -> void:
	add_to_group("magnetic")


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_start = position - rail * start_at
	along = start_at
	_build_rail()


func _rebuild() -> void:
	super()
	# A horseshoe painted on each long side, and a strip that glows while the
	# magnet holds it.
	_glow = Toon.glow(MAGNET_COLOR * 0.35)
	var paint := Toon.make(Palette.RED)
	for side: float in [-1.0, 1.0]:
		var strip := MeshInstance3D.new()
		strip.mesh = Toon.box(Vector3(size.x * 0.8, 0.08, 0.03))
		strip.material_override = _glow
		strip.position = Vector3(0, size.y * 0.3, side * (size.z * 0.5 + 0.015))
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(strip)
		_generated.append(strip)
		var shoe := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.14
		torus.outer_radius = 0.22
		shoe.mesh = torus
		shoe.material_override = paint
		shoe.position = Vector3(0, -size.y * 0.05, side * (size.z * 0.5 + 0.02))
		shoe.rotation.x = PI / 2
		shoe.scale = Vector3(1, 0.4, 1)
		add_child(shoe)
		_generated.append(shoe)


## The track: two iron rails and sleepers under the cart's whole run.
func _build_rail() -> void:
	_rail_node = Node3D.new()
	_rail_node.top_level = true
	add_child(_rail_node)
	var parent := get_parent() as Node3D
	var a := parent.global_transform * _start if parent else _start
	var b := parent.global_transform * (_start + rail) if parent else _start + rail
	var dir := b - a
	var length := dir.length()
	if length < 0.01:
		return
	var y := Vector3.DOWN * (size.y * 0.5 + 0.03)
	var basis := Basis.looking_at(dir / length, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.RIGHT)
	_rail_node.global_transform = Transform3D(basis, (a + b) * 0.5 + y)
	var iron := Toon.world_metal(Palette.IRON)
	var wood := Toon.make(Palette.WOOD_DARK)
	var gauge := minf(size.x, size.z) * 0.35
	for side: float in [-1.0, 1.0]:
		var bar := MeshInstance3D.new()
		bar.mesh = Toon.box(Vector3(0.07, 0.06, length + maxf(size.x, size.z)))
		bar.material_override = iron
		bar.position = Vector3(side * gauge, 0, 0)
		_rail_node.add_child(bar)
	var sleepers := int((length + maxf(size.x, size.z)) / 0.7)
	for i in sleepers + 1:
		var s := MeshInstance3D.new()
		s.mesh = Toon.box(Vector3(gauge * 2.0 + 0.3, 0.04, 0.16))
		s.material_override = wood
		s.position = Vector3(0, -0.04, -(length + maxf(size.x, size.z)) * 0.5 + i * 0.7)
		_rail_node.add_child(s)


func magnet_point() -> Vector3:
	return global_position


## Rolls along the rail toward the point on it nearest `pos` (Bud), stopping
## short of him.
func pull_toward(pos: Vector3, delta: float) -> void:
	_pulled = true
	var parent := get_parent() as Node3D
	var local := parent.global_transform.affine_inverse() * pos if parent else pos
	var length := rail.length()
	if length < 0.01:
		return
	var dir := rail / length
	var t := clampf((local - _start).dot(dir) / length, 0.0, 1.0)
	# Stop short of Bud if he stands on the line of the rail.
	var offset := local - (_start + dir * t * length)
	offset.y = 0.0
	var half_along := absf(dir.x) * size.x * 0.5 + absf(dir.z) * size.z * 0.5
	var half_across := absf(dir.z) * size.x * 0.5 + absf(dir.x) * size.z * 0.5
	if offset.length() < half_across + 0.6:
		var back := (half_along + 0.7) / length
		t = t - back if along < t else t + back
	t = clampf(t, 0.0, 1.0)
	_roll(t, pull_speed, delta)
	if _glow:
		_glow.albedo_color = MAGNET_COLOR * (0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.03))


func release() -> void:
	_pulled = false
	_speed = 0.0
	if _glow:
		_glow.albedo_color = MAGNET_COLOR * 0.35


func _roll(target: float, top_speed: float, delta: float) -> void:
	var length := rail.length()
	var gap := (target - along) * length
	_speed = move_toward(_speed, top_speed, top_speed * 3.0 * delta)
	var step := clampf(gap, -_speed * delta, _speed * delta)
	if absf(gap) < 0.01:
		_speed = 0.0
		return
	along = clampf(along + step / length, 0.0, 1.0)
	position = _start + rail * along


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	if returns and not _pulled and along > start_at:
		_roll(start_at, return_speed, delta)
	_pulled = false


## A switch can set it rolling to the far end (or back, if it's there).
func activate() -> void:
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var target := 0.0 if along > 0.5 else 1.0
	tween.tween_method(func(v: float) -> void:
		along = v
		position = _start + rail * v, along, target, rail.length() / pull_speed)
