@tool
extends StaticBody3D
## An iron carnival lamp post with a glass lantern. The post is solid. With
## `light` on it also casts a small warm light, which costs more on phones,
## so keep that to a few per level. The node's origin is the foot of the post.

@export var height := 2.6:
	set(value):
		height = value
		_queue_rebuild()
@export var light := false:
	set(value):
		light = value
		_queue_rebuild()
@export var glow_color := Palette.BULB

var _generated: Array[Node] = []
var _pending := false
var _bulb: StandardMaterial3D
var _lamp: OmniLight3D
var _time := 0.0


func _ready() -> void:
	_time = randf() * 10.0
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _bulb == null:
		return
	_time += delta
	# A gas flame's slow wobble.
	var f := 0.9 + 0.06 * sin(_time * 7.0) + 0.04 * sin(_time * 13.0)
	_bulb.albedo_color = glow_color * f
	if _lamp:
		_lamp.light_energy = 1.4 * f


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
	_lamp = null
	var iron := Toon.world_metal(Color(0.16, 0.16, 0.2), 0.5)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	_add(Toon.cylinder(0.2, 0.26, 0.3), iron, Vector3(0, 0.15, 0))
	_add(Toon.cylinder(0.05, 0.07, height), iron, Vector3(0, height * 0.5, 0))
	_add(Toon.cylinder(0.1, 0.1, 0.06), brass, Vector3(0, height * 0.35, 0))
	# Lantern: a brass cage round a glowing glass.
	var top := height + 0.05
	_add(Toon.cylinder(0.13, 0.09, 0.06), brass, Vector3(0, top, 0))
	_bulb = Toon.glow(glow_color)
	var glass := _add(Toon.cylinder(0.12, 0.09, 0.32), _bulb, Vector3(0, top + 0.19, 0))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		_add(Toon.box(Vector3(0.025, 0.34, 0.025)), iron, Vector3(cos(a) * 0.12, top + 0.19, sin(a) * 0.12))
	_add(Toon.cylinder(0.0, 0.18, 0.16), iron, Vector3(0, top + 0.43, 0))
	_add(Toon.sphere(0.04), brass, Vector3(0, top + 0.53, 0))
	if light and not Engine.is_editor_hint():
		_lamp = OmniLight3D.new()
		_lamp.light_color = glow_color
		_lamp.omni_range = 5.0
		_lamp.light_energy = 1.4
		_lamp.position.y = top + 0.2
		add_child(_lamp)
		_generated.append(_lamp)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.15
	shape.height = height
	cs.shape = shape
	cs.position.y = height * 0.5
	add_child(cs)
	_generated.append(cs)


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
	return mi
