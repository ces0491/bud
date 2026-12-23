@tool
class_name ShowBell
extends StaticBody3D
## A big brass show bell on a painted bracket, hung where no one can reach
## it. Bud's bark rings it from below, and ringing it calls activate() on
## every node in `targets`. With `once` it only does so the first time.
## The node's origin is the bracket's fixing point; the bell hangs below it.

@export var targets: Array[NodePath] = []
@export var once := true
@export var bracket_color := Palette.RED:
	set(value):
		bracket_color = value
		_queue_rebuild()

const DROP := 0.55

var rung := false

var _generated: Array[Node] = []
var _pending := false
var _swing: Node3D
var _time := 0.0
var _swing_amount := 0.0


func _enter_tree() -> void:
	add_to_group("barkable")


func _ready() -> void:
	_rebuild()


func bark_target() -> Vector3:
	return global_position + Vector3.DOWN * (DROP + 0.4)


func barked(_by: Node3D) -> void:
	_swing_amount = 0.6
	_time = 0.0
	Sfx.play_at("bell", bark_target(), 40.0, 0.85, 0.0)
	Fx.ring_pop(self, bark_target(), Palette.BRASS, 3.0)
	Fx.sparkle(self, bark_target(), Palette.BULB, 16)
	if rung and once:
		return
	rung = true
	for path in targets:
		var t := get_node_or_null(path)
		if t and t.has_method("activate"):
			t.activate()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _swing == null:
		return
	if _swing_amount <= 0.001:
		return
	_time += delta
	_swing_amount *= exp(-delta * 1.4)
	_swing.rotation.x = sin(_time * 9.0) * _swing_amount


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
	var paint := Toon.make(bracket_color)
	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	var iron := Toon.world_metal(Palette.IRON)
	_keep(_mesh(Toon.rounded_box(Vector3(0.24, 0.24, 0.9), 0.04, 2), paint, Vector3(0, 0, -0.3)))
	_keep(_mesh(Toon.rounded_box(Vector3(0.5, 0.5, 0.08), 0.03, 2), paint, Vector3(0, 0, -0.75)))
	_swing = Node3D.new()
	_keep(_swing)
	_swing.add_child(_mesh(Toon.cylinder(0.03, 0.03, DROP * 0.6), iron, Vector3(0, -DROP * 0.3, 0)))
	# The bell: a dome flaring to a wide lip, with a clapper inside.
	_swing.add_child(_mesh(Toon.sphere(0.32), brass, Vector3(0, -DROP - 0.05, 0), Vector3(1.0, 0.9, 1.0)))
	_swing.add_child(_mesh(Toon.cylinder(0.32, 0.5, 0.5), brass, Vector3(0, -DROP - 0.3, 0)))
	_swing.add_child(_mesh(Toon.cylinder(0.53, 0.53, 0.06), brass, Vector3(0, -DROP - 0.55, 0)))
	_swing.add_child(_mesh(Toon.sphere(0.09), iron, Vector3(0, -DROP - 0.62, 0)))
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.55
	cs.shape = shape
	cs.position = Vector3(0, -DROP - 0.3, 0)
	_keep(cs)


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.scale = scl
	return m


func _keep(n: Node) -> void:
	add_child(n)
	_generated.append(n)
