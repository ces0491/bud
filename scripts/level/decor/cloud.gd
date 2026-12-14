@tool
extends Node3D
## Puffy toy cloud that bobs and drifts slowly. Scale the node to resize it.

@export var drift := 1.5
@export var bob := 0.3
@export var puffs := 5:
	set(value):
		puffs = value
		if is_inside_tree():
			_rebuild()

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
	var mat := Toon.make(Color(1, 1, 1), 0.2, 0.4, 0.3)
	mat.set_shader_parameter("shade_tint", Color(0.82, 0.84, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	_puff(Vector3.ZERO, 1.6, mat)
	for i in maxi(puffs - 1, 0):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (1.1 + 0.5 * float(i / 2)) + rng.randf_range(-0.2, 0.2)
		_puff(Vector3(x, rng.randf_range(-0.4, 0.5), rng.randf_range(-0.3, 0.3)), rng.randf_range(0.8, 1.2), mat)


func _puff(pos: Vector3, radius: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.sphere(radius)
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_generated.append(mi)
