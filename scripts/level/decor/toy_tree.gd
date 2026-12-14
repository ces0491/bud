@tool
extends StaticBody3D
## Lollipop-style toy tree with a gently swaying, glossy canopy.
## The node's origin is the base of the trunk.

@export var trunk_height := 1.6:
	set(value):
		trunk_height = value
		_queue_rebuild()
@export var trunk_radius := 0.22:
	set(value):
		trunk_radius = value
		_queue_rebuild()
@export var canopy_radius := 1.1:
	set(value):
		canopy_radius = value
		_queue_rebuild()
@export var canopy_color := Color(0.4, 0.85, 0.45):
	set(value):
		canopy_color = value
		_queue_rebuild()
@export var trunk_color := Color(0.72, 0.48, 0.32):
	set(value):
		trunk_color = value
		_queue_rebuild()
@export var sway := 1.0

var _generated: Array[Node] = []
var _pending := false
var _canopy: Node3D
var _time := 0.0


func _ready() -> void:
	_time = randf() * TAU
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _canopy == null:
		return
	_time += delta
	_canopy.rotation.z = sin(_time * 1.3) * 0.04 * sway
	_canopy.rotation.x = sin(_time * 0.9 + 1.0) * 0.03 * sway
	var breathe := 1.0 + sin(_time * 2.0) * 0.015
	_canopy.scale = Vector3(breathe, 1.0 / breathe, breathe)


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

	var trunk := MeshInstance3D.new()
	trunk.mesh = Toon.cylinder(trunk_radius * 0.75, trunk_radius, trunk_height)
	trunk.material_override = Toon.make(trunk_color, 0.0, 0.15, 0.25)
	trunk.position.y = trunk_height * 0.5
	_add(trunk, self)

	_canopy = Node3D.new()
	_canopy.position.y = trunk_height
	_add(_canopy, self)
	var leaf := Toon.make(canopy_color, 0.03, 0.3, 0.6)
	var leaf_light := Toon.make(canopy_color.lightened(0.15), 0.03, 0.3, 0.6)
	var r := canopy_radius
	_ball(Vector3(0, r * 0.75, 0), r, leaf)
	_ball(Vector3(r * 0.6, r * 0.45, r * 0.2), r * 0.6, leaf_light)
	_ball(Vector3(-r * 0.55, r * 0.5, -r * 0.25), r * 0.55, leaf_light)
	_ball(Vector3(0.1 * r, r * 1.35, 0.1 * r), r * 0.5, leaf_light)

	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = trunk_radius
	shape.height = trunk_height
	cs.shape = shape
	cs.position.y = trunk_height * 0.5
	_add(cs, self)


func _ball(pos: Vector3, radius: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.sphere(radius)
	mi.material_override = mat
	mi.position = pos
	_canopy.add_child(mi)


func _add(n: Node, parent: Node) -> void:
	parent.add_child(n)
	_generated.append(n)
