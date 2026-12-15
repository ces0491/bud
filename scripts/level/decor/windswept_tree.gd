@tool
extends StaticBody3D
## A crooked island tree bent by the storm: a leaning trunk of tapered
## segments and dark, flattened clumps of leaves blown to one side. The
## trunk is solid. The node's origin is the base of the trunk; the tree
## leans along the node's +X.

@export var trunk_height := 1.8:
	set(value):
		trunk_height = value
		_queue_rebuild()
@export var canopy_radius := 1.1:
	set(value):
		canopy_radius = value
		_queue_rebuild()
@export var canopy_color := Color(0.2, 0.34, 0.3):
	set(value):
		canopy_color = value
		_queue_rebuild()
@export var trunk_color := Color(0.27, 0.2, 0.17):
	set(value):
		trunk_color = value
		_queue_rebuild()
## How far the trunk bends over, 0 upright to 1 hard over.
@export_range(0.0, 1.0) var lean := 0.5:
	set(value):
		lean = value
		_queue_rebuild()
@export var seed_value := 1:
	set(value):
		seed_value = value
		_queue_rebuild()
@export var sway := 1.0

const SEGMENTS := 4

var _canopy: Node3D
var _generated: Array[Node] = []
var _pending := false
var _time := 0.0


func _ready() -> void:
	_time = randf() * TAU
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _canopy == null:
		return
	_time += delta
	# Gusts: a slow push downwind with a quicker shiver on top.
	_canopy.rotation.z = (-0.04 - 0.03 * sin(_time * 0.7) - 0.015 * sin(_time * 3.1)) * sway
	_canopy.rotation.x = sin(_time * 0.9 + 1.0) * 0.02 * sway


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
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bark := Toon.make_surface(trunk_color)

	# Trunk: segments that bend further over the higher they go.
	var p := Vector3.ZERO
	var r := 0.17
	var seg_len := trunk_height / SEGMENTS
	for i in SEGMENTS:
		var bend := lean * (0.15 + 0.3 * i) + rng.randf_range(-0.08, 0.08)
		var dir := Vector3(sin(bend), cos(bend), rng.randf_range(-0.1, 0.1)).normalized()
		var top := p + dir * seg_len
		var seg := _add(Toon.cylinder(r * 0.78, r, seg_len + 0.04), bark, (p + top) * 0.5)
		seg.basis = Basis(Quaternion(Vector3.UP, dir))
		p = top
		r *= 0.78
	# A bare branch reaching upwind.
	var branch_dir := Vector3(-0.8, 0.6, rng.randf_range(-0.3, 0.3)).normalized()
	var branch_base := p * 0.62
	var branch := _add(Toon.cylinder(0.03, 0.07, trunk_height * 0.35), bark, branch_base + branch_dir * trunk_height * 0.17)
	branch.basis = Basis(Quaternion(Vector3.UP, branch_dir))

	_canopy = Node3D.new()
	_canopy.position = p
	add_child(_canopy)
	_generated.append(_canopy)
	var leaf := Toon.make_surface(canopy_color)
	leaf.set_shader_parameter("rim_strength", 0.2)
	var dark := Toon.make_surface(canopy_color.darkened(0.3))
	# A cluster of clumps that thins out and trails away downwind.
	var clumps := 7
	for i in clumps:
		var f := float(i) / (clumps - 1)
		var cr := canopy_radius * lerpf(0.72, 0.38, f) * rng.randf_range(0.85, 1.1)
		var offset := Vector3((lerpf(-0.3, 1.25, f) + rng.randf_range(-0.12, 0.12)) * canopy_radius,
				(rng.randf_range(-0.1, 0.45) - f * 0.3) * canopy_radius,
				rng.randf_range(-0.45, 0.45) * canopy_radius * (1.0 - f * 0.5))
		var clump := MeshInstance3D.new()
		clump.mesh = Toon.sphere(cr)
		clump.material_override = dark if i % 3 == 2 else leaf
		clump.position = offset
		clump.scale = Vector3(1.25, 0.75, 1.0)
		_canopy.add_child(clump)

	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.25
	shape.height = trunk_height * 0.8
	cs.shape = shape
	cs.position.y = trunk_height * 0.4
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
