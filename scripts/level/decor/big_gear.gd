@tool
extends Node3D
## A giant machine gear from the Stormfair's works, slowly turning (faces +Z,
## spins around Z).

@export var radius := 2.0:
	set(value):
		radius = value
		_queue_rebuild()
@export var teeth := 12:
	set(value):
		teeth = value
		_queue_rebuild()
@export var color := Palette.BRASS:
	set(value):
		color = value
		_queue_rebuild()
@export var spin_speed := 0.3

var _wheel: Node3D
var _generated: Array[Node] = []
var _pending := false


func _ready() -> void:
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _wheel == null:
		return
	_wheel.rotation.z += spin_speed * delta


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
	_wheel = Node3D.new()
	add_child(_wheel)
	_generated.append(_wheel)
	var mat := Toon.world_metal(color, 0.8)
	var depth := radius * 0.25
	var disk := MeshInstance3D.new()
	disk.mesh = Toon.rounded_cylinder(radius, depth, depth * 0.3)
	disk.material_override = mat
	disk.rotation.x = PI / 2
	_wheel.add_child(disk)
	var tooth := Toon.rounded_box(Vector3(radius * 0.32, radius * 0.3, depth), radius * 0.06, 2)
	for i in teeth:
		var a := TAU * i / teeth
		var mi := MeshInstance3D.new()
		mi.mesh = tooth
		mi.material_override = mat
		mi.position = Vector3(cos(a), sin(a), 0) * (radius + radius * 0.1)
		mi.rotation.z = a
		_wheel.add_child(mi)
	var hub := MeshInstance3D.new()
	hub.mesh = Toon.rounded_cylinder(radius * 0.3, depth * 1.3, depth * 0.2)
	hub.material_override = Toon.world_metal(Palette.IRON, 0.6)
	hub.rotation.x = PI / 2
	_wheel.add_child(hub)
	for i in 4:
		var a := TAU * i / 4 + PI / 4
		var hole := MeshInstance3D.new()
		hole.mesh = Toon.rounded_cylinder(radius * 0.16, depth * 1.05, depth * 0.1)
		hole.material_override = Toon.make(color.darkened(0.45), 0.0, 0.1, 0.3)
		hole.position = Vector3(cos(a), sin(a), 0) * radius * 0.6
		hole.rotation.x = PI / 2
		_wheel.add_child(hole)
