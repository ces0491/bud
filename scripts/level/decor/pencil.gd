@tool
extends Node3D
## Giant toy pencil lying along X: hexagonal painted body, wooden tip,
## pencil lead, metal band and a pink eraser. Decorative only.

@export var length := 8.0:
	set(value):
		length = value
		_queue_rebuild()
@export var radius := 0.5:
	set(value):
		radius = value
		_queue_rebuild()
@export var color := Color(1.0, 0.82, 0.25):
	set(value):
		color = value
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
	var body_len := length * 0.72
	var tip_len := length * 0.16
	var band_len := length * 0.05
	var eraser_len := length * 0.07
	var x := -length * 0.5
	var body := CylinderMesh.new()
	body.top_radius = radius
	body.bottom_radius = radius
	body.height = body_len
	body.radial_segments = 6
	body.rings = 1
	_piece(_rounded_eraser(eraser_len), Color(1.0, 0.6, 0.7), x + eraser_len * 0.5)
	x += eraser_len
	_piece(Toon.cylinder(radius * 1.04, radius * 1.04, band_len), Color(0.82, 0.85, 0.92), x + band_len * 0.5, 1.0)
	x += band_len
	_piece(body, color, x + body_len * 0.5)
	x += body_len
	var tip := CylinderMesh.new()
	tip.top_radius = radius * 0.22
	tip.bottom_radius = radius
	tip.height = tip_len
	tip.radial_segments = 6
	_piece(tip, Color(1.0, 0.85, 0.65), x + tip_len * 0.5)
	x += tip_len
	_piece(Toon.cylinder(0.0, radius * 0.22, length * 0.04), Color(0.3, 0.3, 0.38), x + length * 0.02)


func _rounded_eraser(eraser_length: float) -> Mesh:
	return Toon.rounded_cylinder(radius, eraser_length, radius * 0.3)


func _piece(mesh: Mesh, c: Color, center_x: float, specular: float = 0.5) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Toon.make(c, 0.03, 0.25, specular)
	mi.position = Vector3(center_x, 0, 0)
	mi.rotation.z = -PI / 2
	add_child(mi)
	_generated.append(mi)
