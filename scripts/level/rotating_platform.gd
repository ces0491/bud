@tool
extends ToyPlatform
## A ToyPlatform that spins slowly, like a giant toy gear (attach to an
## AnimatableBody3D). Adds gear teeth around a cylinder.

@export var spin_speed := 0.5
@export var teeth := 12

var _teeth_nodes: Array[Node] = []


func _rebuild() -> void:
	super()
	_add_teeth()


func _add_teeth() -> void:
	for n in _teeth_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_teeth_nodes.clear()
	if platform_shape != PlatformShape.CYLINDER:
		return
	var r := size.x * 0.5
	var mat := Toon.make_surface(side_color)
	var tooth := Toon.rounded_box(Vector3(0.5, size.y * 0.7, 0.45), 0.1, 2)
	for i in teeth:
		var a := TAU * i / teeth
		var mi := MeshInstance3D.new()
		mi.mesh = tooth
		mi.material_override = mat
		mi.position = Vector3(cos(a) * (r + 0.15), -size.y * 0.1, sin(a) * (r + 0.15))
		mi.rotation.y = -a
		add_child(mi)
		_teeth_nodes.append(mi)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	rotation.y += spin_speed * delta
