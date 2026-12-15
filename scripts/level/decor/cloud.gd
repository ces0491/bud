@tool
extends Node3D
## A storm cloud: heavy, dark puffs with lit tops that drift and bob. With
## `lightning` on, it flashes from inside now and then. Scale the node to
## resize it.

@export var drift := 1.5
@export var bob := 0.3
@export var puffs := 5:
	set(value):
		puffs = value
		if is_inside_tree():
			_rebuild()
@export var lightning := false
@export var top_color := Color(0.42, 0.4, 0.56)
@export var belly_color := Color(0.17, 0.16, 0.26)

var _origin := Vector3.ZERO
var _time := 0.0
var _generated: Array[Node] = []
var _flash_mat: ShaderMaterial
var _next_flash := 0.0
var _flash := 0.0


func _ready() -> void:
	_origin = position
	_time = randf() * TAU
	_next_flash = randf_range(3.0, 9.0)
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	position = _origin + Vector3(sin(_time * 0.12) * drift, sin(_time * 0.6) * bob, 0)
	if not lightning:
		return
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = randf_range(4.0, 11.0)
		_flash = 0.35
	if _flash > 0.0:
		_flash -= delta
		# A double flicker, the way sheet lightning does.
		var on := _flash > 0.25 or (_flash > 0.08 and _flash < 0.17)
		_flash_mat.set_shader_parameter("emission_strength", 1.6 if on else 0.0)


func _rebuild() -> void:
	for n in _generated:
		if is_instance_valid(n):
			n.queue_free()
	_generated.clear()
	var top := _material(top_color, 0.35)
	var belly := _material(belly_color, 0.12)
	_flash_mat = _material(belly_color.lerp(Color(0.75, 0.8, 1.0), 0.6), 0.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	# A flat, dark base layer, with lighter puffs heaped on top.
	_puff(Vector3(0, -0.5, 0), 1.7, belly, Vector3(1.6, 0.55, 1.0))
	_puff(Vector3.ZERO, 1.5, _flash_mat if lightning else belly, Vector3(1.0, 0.8, 0.9))
	_puff(Vector3(0, 0.55, 0), 1.25, top, Vector3.ONE)
	for i in maxi(puffs - 1, 0):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (1.2 + 0.55 * float(i / 2)) + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(0.75, 1.1)
		_puff(Vector3(x, rng.randf_range(0.0, 0.5), rng.randf_range(-0.3, 0.3)), r, top, Vector3.ONE)
		_puff(Vector3(x * 0.95, -0.35, rng.randf_range(-0.2, 0.2)), r * 1.1, belly, Vector3(1.2, 0.6, 1.0))


func _material(color: Color, rim: float) -> ShaderMaterial:
	var m := Toon.make(color, 0.0, rim, 0.0)
	m.set_shader_parameter("shade_tint", Color(0.45, 0.42, 0.62))
	m.set_shader_parameter("wrap", 0.7)
	m.set_shader_parameter("rim_color", Color(1.0, 0.72, 0.55))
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
