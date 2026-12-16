@tool
extends Node3D
## A fair-weather cloud: white puffs heaped on a shaded base, drifting and
## bobbing. Scale the node to resize it.

@export var drift := 1.5
@export var bob := 0.3
@export var puffs := 5:
	set(value):
		puffs = value
		if is_inside_tree():
			_rebuild()
@export var top_color := Color(0.97, 0.97, 1.0)
@export var belly_color := Color(0.76, 0.81, 0.92)

var _origin := Vector3.ZERO
var _time := 0.0
var _generated: Array[Node] = []


func _ready() -> void:
	_origin = position
	_time = randf() * TAU
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	position = _origin + Vector3(sin(_time * 0.12) * drift, sin(_time * 0.6) * bob, 0)


func _rebuild() -> void:
	for n in _generated:
		if is_instance_valid(n):
			n.queue_free()
	_generated.clear()
	var top := _material(top_color, 0.35)
	var belly := _material(belly_color, 0.12)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	# A flat, shaded base layer, with white puffs heaped on top.
	_puff(Vector3(0, -0.5, 0), 1.7, belly, Vector3(1.6, 0.55, 1.0))
	_puff(Vector3.ZERO, 1.5, belly, Vector3(1.0, 0.8, 0.9))
	_puff(Vector3(0, 0.55, 0), 1.25, top, Vector3.ONE)
	for i in maxi(puffs - 1, 0):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (1.2 + 0.55 * float(i / 2)) + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(0.75, 1.1)
		_puff(Vector3(x, rng.randf_range(0.0, 0.5), rng.randf_range(-0.3, 0.3)), r, top, Vector3.ONE)
		_puff(Vector3(x * 0.95, -0.35, rng.randf_range(-0.2, 0.2)), r * 1.1, belly, Vector3(1.2, 0.6, 1.0))


func _material(color: Color, rim: float) -> ShaderMaterial:
	var m := Toon.make(color, 0.0, rim, 0.0)
	m.set_shader_parameter("shade_tint", Color(0.72, 0.78, 0.92))
	m.set_shader_parameter("wrap", 0.7)
	m.set_shader_parameter("rim_color", Color(1.0, 0.97, 0.9))
	return m


func _puff(pos: Vector3, radius: float, mat: Material, scl: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.sphere(radius)
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_generated.append(mi)
