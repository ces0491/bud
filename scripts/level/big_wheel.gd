@tool
class_name BigWheel
extends Node3D
## The Big Wheel: a ring of spokes and bulbs turning on an A-frame, with
## gondolas that stay level as they go round. The gondolas are ridable
## platforms; the ring, spokes and frame have no collision, so they don't
## get in the camera's way. The wheel turns in its local XY plane, the
## gondolas hang in front of the ring (+Z), and you board them from the
## front or the sides.
##
## deactivate() brings it to a stop (at once with `instant`), as a part's
## stops does; activate() starts it again.
## The node's origin is the hub.

@export var radius := 7.0:
	set(value):
		radius = value
		_queue_rebuild()
@export var gondolas := 8:
	set(value):
		gondolas = value
		_queue_rebuild()
## Seconds for one turn; negative turns it the other way.
@export var period := 26.0
@export var active := true
## Where the first gondola starts, in degrees round from the bottom.
@export var start_angle := 0.0:
	set(value):
		start_angle = value
		_queue_rebuild()
## How far below the hub the frame's feet stand.
@export var ground_depth := 9.5:
	set(value):
		ground_depth = value
		_queue_rebuild()
@export var gondola_size := Vector3(2.2, 0.25, 2.0)

const HANG := 1.5
const RIM_Z := -1.3
const STOP_TIME := 2.0

var _generated: Array[Node] = []
var _pending := false
var _spin: Node3D
var _cars: Array[Node3D] = []
var _angle := 0.0
## 1 while turning, easing to 0 as it stops.
var _drive := 1.0
var _bulbs: Array[StandardMaterial3D] = []
var _time := 0.0


func _ready() -> void:
	_rebuild()
	if Engine.is_editor_hint():
		return
	_drive = 1.0 if active else 0.0


## Where gondola `i` hangs from, in the wheel's space, at the current angle.
func hang_point(i: int) -> Vector3:
	var a := _angle + deg_to_rad(start_angle) + TAU * i / maxi(gondolas, 1) - PI / 2
	return Vector3(cos(a) * radius, sin(a) * radius, 0.0)


## The middle of gondola `i`'s floor, in world space.
func gondola_top(i: int) -> Vector3:
	return global_transform * (hang_point(i) + Vector3(0, -HANG + gondola_size.y * 0.5, 0))


func is_turning() -> bool:
	return _drive > 0.0


func activate() -> void:
	if active:
		return
	active = true
	Sfx.play("switch", 1.0, 0.0, 0.0)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "_drive", 1.0, STOP_TIME)


func deactivate(instant: bool = false) -> void:
	active = false
	if instant:
		_drive = 0.0
		return
	Sfx.play_at("clank", global_position, 60.0, 0.6)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "_drive", 0.0, STOP_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _spin == null:
		return
	_time += delta
	if absf(period) > 0.01:
		_angle = wrapf(_angle + TAU / period * delta * _drive, 0.0, TAU)
	_spin.rotation.z = _angle
	for i in _cars.size():
		_cars[i].global_transform = global_transform * Transform3D(Basis.IDENTITY, hang_point(i))
	for k in _bulbs.size():
		var on := 0.55 + 0.45 * sin(_time * 3.0 - k * 1.3)
		_bulbs[k].albedo_color = (Palette.BULB if k % 2 == 0 else Palette.NEON_PINK) * (0.35 + 0.65 * on * maxf(_drive, 0.3))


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
	_cars.clear()
	_bulbs.clear()
	var iron := Toon.world_metal(Palette.IRON)
	var paint := Toon.make(Palette.CREAM)
	var red := Toon.make(Palette.RED)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)

	# The A-frame: two pairs of legs from the hub down to the ground, behind
	# the ring so the gondolas pass in front of them.
	for z: float in [RIM_Z - 0.4, RIM_Z - 1.3]:
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(side * ground_depth * 0.55, -ground_depth, z)
			var top := Vector3(0, 0, z)
			var leg := MeshInstance3D.new()
			var length := top.distance_to(foot)
			leg.mesh = Toon.box(Vector3(0.28, length, 0.28))
			leg.material_override = red
			leg.transform = Transform3D(Basis(Quaternion(Vector3.UP, (top - foot).normalized())), (top + foot) * 0.5)
			_keep(leg)
	_keep(_mesh(Toon.cylinder(0.45, 0.45, 1.6), brass, Vector3(0, 0, RIM_Z - 0.7), Vector3(PI / 2, 0, 0)))

	_spin = Node3D.new()
	_spin.position = Vector3(0, 0, RIM_Z)
	_keep(_spin)
	for ring_r: float in [radius, radius * 0.55]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = ring_r - 0.12
		torus.outer_radius = ring_r + 0.12
		torus.rings = 96
		ring.mesh = torus
		ring.material_override = paint
		ring.rotation.x = PI / 2
		_spin.add_child(ring)
	var spokes := maxi(gondolas, 1) * 2
	for k in spokes:
		var a := TAU * k / spokes
		var spoke := MeshInstance3D.new()
		spoke.mesh = Toon.box(Vector3(0.12, radius, 0.12))
		spoke.material_override = iron
		spoke.rotation.z = a
		spoke.position = Vector3(-sin(a), cos(a), 0) * radius * 0.5
		_spin.add_child(spoke)
	var bulb_count := maxi(gondolas, 1) * 4
	for k in bulb_count:
		var a := TAU * (k + 0.5) / bulb_count
		var mat := Toon.glow(Palette.BULB * 0.6)
		_bulbs.append(mat)
		var bulb := MeshInstance3D.new()
		bulb.mesh = Toon.sphere(0.12)
		bulb.material_override = mat
		bulb.position = Vector3(cos(a), sin(a), 0.15) * Vector3(radius, radius, 1.0)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spin.add_child(bulb)
	_spin.add_child(_mesh(Toon.star(1.0, 0.45, 0.2, 8), brass, Vector3(0, 0, 0.3), Vector3.ZERO))

	for i in gondolas:
		var car := _build_car(i, red, brass, iron)
		_cars.append(car)
		car.transform = Transform3D(Basis.IDENTITY, hang_point(i))


## A gondola: a floor with a painted skirt, a back rail, and the arm that
## reaches back to the ring. Ridable outside the editor.
func _build_car(i: int, red: Material, brass: Material, iron: Material) -> Node3D:
	var car: Node3D
	if Engine.is_editor_hint():
		car = Node3D.new()
	else:
		var body := AnimatableBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = gondola_size
		cs.shape = shape
		cs.position = Vector3(0, -HANG, 0)
		body.add_child(cs)
		var rail := CollisionShape3D.new()
		var rail_shape := BoxShape3D.new()
		rail_shape.size = Vector3(gondola_size.x, 0.7, 0.12)
		rail.shape = rail_shape
		rail.position = Vector3(0, -HANG + 0.45, -gondola_size.z * 0.5 + 0.06)
		body.add_child(rail)
		car = body
	car.name = "Gondola%d" % i
	_keep(car)
	var colors := [Palette.TEAL, Palette.SIGNAL, Palette.NEON_PINK, Palette.BRASS]
	var paint := Toon.make(colors[i % colors.size()])
	var deck := Toon.make(Palette.WOOD)
	car.add_child(_mesh(Toon.rounded_box(gondola_size, 0.06, 2), paint, Vector3(0, -HANG, 0), Vector3.ZERO))
	car.add_child(_mesh(Toon.box(Vector3(gondola_size.x - 0.2, 0.04, gondola_size.z - 0.2)), deck,
			Vector3(0, -HANG + gondola_size.y * 0.5 + 0.01, 0), Vector3.ZERO))
	car.add_child(_mesh(Toon.rounded_box(Vector3(gondola_size.x, 0.1, 0.12), 0.03, 2), brass,
			Vector3(0, -HANG + 0.8, -gondola_size.z * 0.5 + 0.06), Vector3.ZERO))
	for side: float in [-1.0, 1.0]:
		car.add_child(_mesh(Toon.cylinder(0.04, 0.04, 0.7), brass,
				Vector3(side * (gondola_size.x * 0.5 - 0.06), -HANG + 0.45, -gondola_size.z * 0.5 + 0.06), Vector3.ZERO))
	# The hanger: a bar up from the back of the floor to the pin, and the
	# pin back to the ring.
	car.add_child(_mesh(Toon.box(Vector3(0.1, HANG, 0.1)), iron, Vector3(0, -HANG * 0.5, -gondola_size.z * 0.5 + 0.06), Vector3.ZERO))
	var back := -gondola_size.z * 0.5 + 0.06
	car.add_child(_mesh(Toon.cylinder(0.06, 0.06, back - RIM_Z + 0.1), iron,
			Vector3(0, 0, (back + RIM_Z) * 0.5), Vector3(PI / 2, 0, 0)))
	car.add_child(_mesh(Toon.rounded_box(Vector3(gondola_size.x + 0.1, 0.12, gondola_size.z + 0.1), 0.04, 2), red,
			Vector3(0, -HANG - gondola_size.y * 0.5 - 0.06, 0), Vector3.ZERO))
	return car


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	return m


func _keep(n: Node) -> void:
	add_child(n)
	_generated.append(n)
