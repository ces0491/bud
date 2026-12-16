@tool
class_name StormGust
extends Area3D
## A box of air the storm blows through. Streaks of wind and a few leaves
## build up for `warn` seconds, then for `gust` seconds the wind pushes the
## character you control along `direction` at up to `strength` m/s. Walking
## into it slows you; standing in it carries you, off an edge if you let it.
## It pushes only the character you control: the partner can't brace itself.
## The node's origin is the centre of the bottom of the box.

@export var size := Vector3(10, 4, 6):
	set(value):
		size = value
		_queue_rebuild()
@export var direction := Vector3(1, 0, 0):
	set(value):
		direction = value
		_queue_rebuild()
@export var strength := 6.0
@export var period := 6.0
@export var warn := 1.0
@export var gust := 2.2
@export var phase := 0.0

enum State { CALM, WARN, GUST }

var state := State.CALM

var _time := 0.0
var _generated: Array[Node] = []
var _pending := false
var _streaks: CPUParticles3D
var _leaves: CPUParticles3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_rebuild()


func state_at(t: float) -> State:
	var c := fposmod(t + phase, period)
	if c >= period - gust:
		return State.GUST
	if c >= period - gust - warn:
		return State.WARN
	return State.CALM


## How hard the wind is blowing, 0 to 1: it rises and falls over the gust.
func force_at(t: float) -> float:
	var c := fposmod(t + phase, period) - (period - gust)
	if c < 0.0:
		return 0.0
	return sin(PI * clampf(c / gust, 0.0, 1.0)) ** 0.5


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _streaks == null:
		return
	_time += delta
	var was := state
	state = state_at(_time)
	if state != was and state == State.WARN:
		Sfx.play_at("gust", global_position, 30.0)
	_streaks.emitting = state != State.CALM
	_leaves.emitting = state == State.GUST
	_streaks.speed_scale = 1.6 if state == State.GUST else 0.8
	if state != State.GUST:
		return
	var push := _flat_dir() * strength * force_at(_time)
	for body in get_overlapping_bodies():
		var c := body as PlayableCharacter
		if c != null and (c.player_controlled or c.puppet):
			c.wind = push


func _flat_dir() -> Vector3:
	var d := Vector3(direction.x, 0.0, direction.z)
	return d.normalized() if d.length_squared() > 0.0001 else Vector3.RIGHT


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
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position.y = size.y * 0.5
	_keep(cs)
	if Engine.is_editor_hint():
		return
	var dir := _flat_dir()
	# Streaks start on the upwind side and blow across the box.
	var start := -dir * (absf(dir.x) * size.x + absf(dir.z) * size.z) * 0.45
	_streaks = _particles(18, 1.2, start, dir, 9.0, Color(0.9, 0.9, 1.0, 0.35))
	_streaks.mesh = _streak_mesh()
	_streaks.material_override = _streak_material()
	_streaks.particle_flag_align_y = true
	_leaves = _particles(10, 1.6, start, dir, 7.0, Color(0.95, 0.55, 0.25))
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.12, 0.08)
	_leaves.mesh = leaf
	var leaf_mat := Toon.glow(Color(0.85, 0.45, 0.22))
	leaf_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_leaves.material_override = leaf_mat
	_leaves.angular_velocity_min = -400.0
	_leaves.angular_velocity_max = 400.0


func _particles(amount: int, life: float, start: Vector3, dir: Vector3, speed: float, color: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	var across := Vector3(absf(dir.z), 0, absf(dir.x))
	p.emission_box_extents = across * Vector3(size.x, 0, size.z) * 0.5 + Vector3(0, size.y * 0.4, 0) + dir.abs() * 1.0
	p.position = start + Vector3.UP * size.y * 0.5
	p.direction = dir
	p.spread = 4.0
	p.initial_velocity_min = speed * 0.8
	p.initial_velocity_max = speed
	p.gravity = Vector3.ZERO
	p.color = color
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_keep(p)
	return p


## A streak of wind: two thin strips crossed along Y, which the particles
## turn to point along their velocity, so it reads from any side.
func _streak_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var length := 1.4
	var w := 0.03
	for across: Vector3 in [Vector3(w, 0, 0), Vector3(0, 0, w)]:
		var a := -across + Vector3.DOWN * length * 0.5
		var b := across + Vector3.DOWN * length * 0.5
		var c := across + Vector3.UP * length * 0.5
		var d := -across + Vector3.UP * length * 0.5
		verts.append_array([a, b, c, a, c, d])
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Fades out at both ends of the streak.
func _streak_material() -> StandardMaterial3D:
	var tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _keep(n: Node) -> void:
	add_child(n)
	_generated.append(n)
