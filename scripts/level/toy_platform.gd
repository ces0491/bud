@tool
class_name ToyPlatform
extends StaticBody3D
## Rounded toy platform with a thick "frosting" top and little icing drips.
## Edit size and colours in the Inspector; it rebuilds live in the editor.
## The node's origin is the centre of the platform (top = origin + size.y / 2).

enum PlatformShape { BOX, CYLINDER }

@export var platform_shape: PlatformShape = PlatformShape.BOX:
	set(value):
		platform_shape = value
		_queue_rebuild()
## For cylinders, size.x is the diameter.
@export var size := Vector3(4, 1, 4):
	set(value):
		size = value
		_queue_rebuild()
@export var top_color := Color(0.5, 0.88, 0.42):
	set(value):
		top_color = value
		_queue_rebuild()
@export var side_color := Color(1.0, 0.82, 0.58):
	set(value):
		side_color = value
		_queue_rebuild()
@export var corner_radius := 0.25:
	set(value):
		corner_radius = value
		_queue_rebuild()
@export var frosting := true:
	set(value):
		frosting = value
		_queue_rebuild()
@export var drips := true:
	set(value):
		drips = value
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

	var cylinder := platform_shape == PlatformShape.CYLINDER
	var radius := size.x * 0.5
	var frost := minf(0.32, size.y * 0.5) if frosting else 0.0

	var body_mesh: Mesh
	if cylinder:
		body_mesh = Toon.rounded_cylinder(radius, size.y, corner_radius)
	else:
		body_mesh = Toon.rounded_box(size, corner_radius)
	_add_mesh(body_mesh, Toon.make_surface(side_color if frosting else top_color), Vector3.ZERO)

	if frosting:
		var frost_y := size.y * 0.5 - frost * 0.5
		var frost_r := minf(corner_radius + 0.05, frost * 0.5)
		var frost_mesh: Mesh
		if cylinder:
			frost_mesh = Toon.rounded_cylinder(radius + 0.05, frost, frost_r)
		else:
			frost_mesh = Toon.rounded_box(Vector3(size.x + 0.1, frost, size.z + 0.1), frost_r)
		_add_mesh(frost_mesh, Toon.make_surface(top_color), Vector3(0, frost_y, 0))
		if drips:
			_add_drips(cylinder, radius, size.y * 0.5 - frost)

	var cs := CollisionShape3D.new()
	if cylinder:
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = size.y
		cs.shape = shape
	else:
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
	add_child(cs)
	_generated.append(cs)


func _add_mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
	return mi


func _add_drips(cylinder: bool, radius: float, frost_bottom: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name) ^ hash(size)
	var spots: Array[Vector3] = []
	if cylinder:
		var count := int(TAU * radius / 0.7)
		for i in count:
			var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / count
			spots.append(Vector3(cos(a) * (radius + 0.03), 0, sin(a) * (radius + 0.03)))
	else:
		var hx := size.x * 0.5 + 0.03
		var hz := size.z * 0.5 + 0.03
		for edge in 4:
			var length := size.x if edge < 2 else size.z
			var count := maxi(1, int(length / 0.75))
			for i in count:
				var t := (i + 0.5 + rng.randf_range(-0.25, 0.25)) / count - 0.5
				match edge:
					0: spots.append(Vector3(t * size.x, 0, hz))
					1: spots.append(Vector3(t * size.x, 0, -hz))
					2: spots.append(Vector3(hx, 0, t * size.z))
					3: spots.append(Vector3(-hx, 0, t * size.z))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Toon.capsule(0.075, 0.34)
	mm.instance_count = spots.size()
	for i in spots.size():
		var length := rng.randf_range(0.45, 1.0)
		var xform := Transform3D(Basis.from_scale(Vector3(1.0, length, 1.0)), spots[i] + Vector3(0, frost_bottom + 0.06 - 0.17 * length, 0))
		mm.set_instance_transform(i, xform)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Toon.make_surface(top_color)
	add_child(mmi)
	_generated.append(mmi)
