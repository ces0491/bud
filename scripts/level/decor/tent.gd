@tool
extends StaticBody3D
## A small striped carnival tent with a scalloped valance and a pennant on
## top. Solid. The node's origin is the centre of its floor.

@export var radius := 1.6:
	set(value):
		radius = value
		_queue_rebuild()
@export var stripe_a := Palette.RED:
	set(value):
		stripe_a = value
		_queue_rebuild()
@export var stripe_b := Palette.CREAM:
	set(value):
		stripe_b = value
		_queue_rebuild()

const SIDES := 12

var _flag: Node3D
var _generated: Array[Node] = []
var _pending := false
var _time := 0.0


func _ready() -> void:
	_time = randf() * TAU
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _flag == null:
		return
	_time += delta
	_flag.rotation.y = sin(_time * 2.3) * 0.25 - 0.2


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
	var wall_h := radius * 0.95
	var roof_h := radius * 0.9
	var a_mat := Toon.make_surface(stripe_a)
	var b_mat := Toon.make_surface(stripe_b)
	# Walls and roof as wedge panels, alternating colour.
	for s in SIDES:
		# Offset half a panel so one panel faces +Z, where the door goes.
		var a0 := TAU * (s - 0.5) / SIDES
		var a1 := TAU * (s + 0.5) / SIDES
		var mat := a_mat if s % 2 == 0 else b_mat
		var mid := (a0 + a1) * 0.5
		var out := Vector3(cos(mid), 0, sin(mid))
		_add(_panel(Vector3(cos(a0) * radius, 0, sin(a0) * radius), Vector3(cos(a1) * radius, 0, sin(a1) * radius),
				Vector3(cos(a1) * radius, wall_h, sin(a1) * radius), Vector3(cos(a0) * radius, wall_h, sin(a0) * radius), out), mat)
		var r := radius * 1.12
		var peak := Vector3(0, wall_h + roof_h, 0)
		_add(_panel(Vector3(cos(a0) * r, wall_h - 0.05, sin(a0) * r), Vector3(cos(a1) * r, wall_h - 0.05, sin(a1) * r),
				peak, peak, out + Vector3.UP), mat)
		# Scalloped valance under the roof edge.
		var scallop := _add(Toon.sphere(radius * 0.13), b_mat if s % 2 == 0 else a_mat,
				Vector3(cos(mid) * r * 0.98, wall_h - 0.08, sin(mid) * r * 0.98))
		scallop.scale = Vector3(1.0, 0.55, 1.0)
	# A dark doorway on the +Z side.
	var door := _add(Toon.box(Vector3(radius * 0.42, wall_h * 0.8, 0.05)), Toon.make_surface(Palette.INK), Vector3(0, wall_h * 0.4, radius * 0.97))
	door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := wall_h + roof_h
	_add(Toon.cylinder(0.03, 0.04, radius * 0.5), Toon.world_metal(Palette.BRASS), Vector3(0, top + radius * 0.2, 0))
	_flag = Node3D.new()
	_flag.position = Vector3(0, top + radius * 0.4, 0)
	add_child(_flag)
	_generated.append(_flag)
	var pennant := MeshInstance3D.new()
	pennant.mesh = Toon.box(Vector3(radius * 0.35, radius * 0.16, 0.02))
	pennant.material_override = Toon.make_surface(Palette.SIGNAL)
	pennant.position.x = radius * 0.18
	_flag.add_child(pennant)

	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = wall_h + roof_h * 0.5
	cs.shape = shape
	cs.position.y = shape.height * 0.5
	add_child(cs)
	_generated.append(cs)


## A flat quad (or a triangle, if c == d) facing the `outward` side.
func _panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> ArrayMesh:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(outward) < 0.0:
		n = -n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Toon._tri(st, a, b, c, n, n, n)
	if c != d:
		Toon._tri(st, a, c, d, n, n, n)
	return st.commit()


func _add(mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
	return mi
