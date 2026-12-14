@tool
extends Node3D
## Big soft rainbow made of glowing bands. Place it so its lower half sits
## below the water or behind the islands.

const BANDS: Array[Color] = [
	Color(1.0, 0.45, 0.5), Color(1.0, 0.7, 0.35), Color(1.0, 0.92, 0.4),
	Color(0.5, 0.9, 0.5), Color(0.45, 0.7, 1.0), Color(0.7, 0.55, 1.0)]

@export var radius := 45.0:
	set(value):
		radius = value
		_queue_rebuild()
@export var band_width := 1.6:
	set(value):
		band_width = value
		_queue_rebuild()
@export var opacity := 0.5:
	set(value):
		opacity = value
		_queue_rebuild()

var _generated: Array[Node] = []
var _pending := false


func _ready() -> void:
	_rebuild()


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
	for i in BANDS.size():
		var outer := radius - i * band_width
		var torus := TorusMesh.new()
		torus.outer_radius = outer
		torus.inner_radius = outer - band_width
		torus.rings = 96
		torus.ring_segments = 8
		var mi := MeshInstance3D.new()
		mi.mesh = torus
		var mat := Toon.glow(BANDS[i], opacity)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_fog = true
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.x = PI / 2
		add_child(mi)
		_generated.append(mi)
