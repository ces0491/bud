@tool
extends Node3D
## A cluster of little toy flowers, drawn efficiently with MultiMeshes.
## Place the node on the ground.

const PETAL_COLORS: Array[Color] = [
	Color(1.0, 0.45, 0.6), Color(1.0, 0.85, 0.3), Color(0.6, 0.5, 1.0),
	Color(1.0, 1.0, 1.0), Color(1.0, 0.6, 0.3), Color(0.45, 0.75, 1.0),
]

@export var count := 9:
	set(value):
		count = value
		_queue_rebuild()
@export var radius := 1.3:
	set(value):
		radius = value
		_queue_rebuild()
@export var seed_value := 1:
	set(value):
		seed_value = value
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

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stems := _multimesh(Toon.cylinder(0.018, 0.022, 0.3), Toon.make(Color(0.3, 0.7, 0.35), 0.0, 0.1, 0.2), false)
	var heads := _multimesh(_petal_ring(), Toon.make(Color(1, 1, 1), 0.05, 0.25, 0.6), true)
	var centers := _multimesh(Toon.sphere(0.045), Toon.make(Color(1.0, 0.85, 0.25), 0.1), false)
	for mm in [stems, heads, centers]:
		(mm as MultiMesh).instance_count = count

	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var pos := Vector3(cos(a) * d, 0, sin(a) * d)
		var s := rng.randf_range(0.8, 1.3)
		var rot := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		stems.set_instance_transform(i, Transform3D(rot, pos + Vector3(0, 0.15 * s, 0)))
		heads.set_instance_transform(i, Transform3D(rot, pos + Vector3(0, 0.3 * s, 0)))
		heads.set_instance_color(i, PETAL_COLORS[rng.randi() % PETAL_COLORS.size()])
		centers.set_instance_transform(i, Transform3D(rot, pos + Vector3(0, 0.31 * s, 0)))


func _multimesh(mesh: Mesh, mat: Material, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_generated.append(mmi)
	return mm


func _petal_ring() -> ArrayMesh:
	var st := SurfaceTool.new()
	var petal := Toon.sphere(0.065)
	for i in 5:
		var a := TAU * i / 5.0
		var xform := Transform3D(Basis.from_scale(Vector3(1.0, 0.45, 1.0)), Vector3(cos(a) * 0.07, 0, sin(a) * 0.07))
		st.append_from(petal, 0, xform)
	return st.commit()
