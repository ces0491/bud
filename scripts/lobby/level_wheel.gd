@tool
class_name LevelWheel
extends Node3D
## The Big Wheel in the lobby: one gondola for each level, painted in the
## level's colour with its number on the front, and dark if it can't be
## played yet. `select()` turns the wheel until that gondola reaches the
## boarding platform at the bottom, and the gondolas swing as it stops. The
## node's origin is the ground between the legs; the wheel faces +Z.

@export var radius := 3.2:
	set(value):
		radius = value
		_queue_rebuild()
@export var hub_height := 4.2:
	set(value):
		hub_height = value
		_queue_rebuild()

const DEPTH := 0.42
const CAR := Vector3(0.78, 0.56, 0.62)
const HANG := 0.62

var selected := 0

var _turn := 0.0
var _spin := 0.0
var _target := 0.0
var _time := 0.0
var _generated: Array[Node] = []
var _pending := false
var _wheel: Node3D
var _cars: Array[Node3D] = []
var _car_lamps: Array[StandardMaterial3D] = []
var _bulbs: Array[StandardMaterial3D] = []
var _playable: Array[bool] = []


func _ready() -> void:
	_rebuild()


## Turns the wheel to bring gondola `index` to the bottom, the short way round.
func select(index: int, instant: bool = false) -> void:
	var count := maxi(_cars.size(), 1)
	selected = posmod(index, count)
	var want := -TAU * selected / count
	var diff := wrapf(want - _target, -PI, PI)
	_target += diff
	if instant:
		_turn = _target
		_spin = 0.0


## Where the selected gondola hangs, for pointing the camera.
func boarding_point() -> Vector3:
	return global_transform * Vector3(0, hub_height - radius - HANG, 0)


func _process(delta: float) -> void:
	if _wheel == null:
		return
	_time += delta
	# A heavy wheel on a spring: it eases off, overshoots a touch and settles.
	var accel := (_target - _turn) * 26.0 - _spin * 9.0
	_spin += accel * delta
	_turn += _spin * delta
	_wheel.rotation.z = _turn
	for i in _cars.size():
		# Gondolas hang level whatever the wheel does, and swing back against
		# its turn.
		var swing := clampf(-accel * 0.012, -0.5, 0.5) + sin(_time * 1.3 + i) * 0.03
		_cars[i].rotation.z = -_turn + swing
		var lit := 1.0 if _playable[i] else 0.0
		if i == selected and _playable[i]:
			lit = 1.2 + 0.25 * sin(_time * 4.0)
		_car_lamps[i].albedo_color = Palette.BULB.lerp(Color(0.2, 0.17, 0.16), 1.0 - clampf(lit, 0.0, 1.0)) * maxf(lit, 1.0)
	for i in _bulbs.size():
		var k := 0.5 + 0.5 * sin(TAU * (_time * 0.5 - float(i) / _bulbs.size()))
		_bulbs[i].albedo_color = Palette.BULB.darkened(0.45 * k)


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
	_car_lamps.clear()
	_bulbs.clear()
	_playable.clear()
	var iron := Toon.world_metal(Color(0.2, 0.19, 0.27), 0.5)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var wood := Toon.make_surface(Palette.WOOD_DARK)
	var hub := Vector3(0, hub_height, 0)

	# A-frame legs either side of the wheel, braced, on iron feet.
	for z: float in [-DEPTH - 0.18, DEPTH + 0.18]:
		for x: float in [-1.0, 1.0]:
			var foot := Vector3(x * radius * 0.62, 0, z)
			_beam(self, foot, hub + Vector3(0, 0, z), 0.13, iron)
			_add(self, Toon.box(Vector3(0.36, 0.12, 0.36)), iron, foot + Vector3(0, 0.06, 0))
		_beam(self, Vector3(-radius * 0.31, hub_height * 0.5, z), Vector3(radius * 0.31, hub_height * 0.5, z), 0.08, iron)
	var axle := _add(self, Toon.cylinder(0.12, 0.12, DEPTH * 2.0 + 0.6), brass, hub)
	axle.rotation.x = PI / 2.0

	# Boarding platform with steps, under the bottom gondola.
	var deck_y := 0.16
	_add(self, Toon.rounded_box(Vector3(1.9, deck_y * 2.0, 1.5), 0.04), Toon.make_surface(Palette.WOOD), Vector3(0, deck_y * 0.5 - 0.08, 0.15))
	_add(self, Toon.box(Vector3(1.94, 0.05, 1.54)), brass, Vector3(0, deck_y, 0.15))

	# The wheel itself: two rims, spokes, cross-pins and bulbs.
	_wheel = Node3D.new()
	_wheel.position = hub
	add_child(_wheel)
	_generated.append(_wheel)
	_add(_wheel, Toon.cylinder(0.42, 0.42, DEPTH * 2.0 + 0.1), brass, Vector3.ZERO).rotation.x = PI / 2.0
	var count := Levels.LIST.size()
	for z: float in [-DEPTH, DEPTH]:
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = radius - 0.06
		torus.outer_radius = radius + 0.06
		torus.rings = 48
		rim.mesh = torus
		rim.material_override = iron
		rim.rotation.x = PI / 2.0
		rim.position.z = z
		_wheel.add_child(rim)
		var inner := rim.duplicate() as MeshInstance3D
		var torus2 := TorusMesh.new()
		torus2.inner_radius = radius * 0.55 - 0.04
		torus2.outer_radius = radius * 0.55 + 0.04
		torus2.rings = 40
		inner.mesh = torus2
		_wheel.add_child(inner)
		for i in count * 2:
			var a := TAU * i / (count * 2) - PI / 2.0
			var tip := Vector3(cos(a), sin(a), 0) * radius + Vector3(0, 0, z)
			_beam(_wheel, Vector3(0, 0, z), tip, 0.05, iron)
	for i in 3:
		_bulbs.append(Toon.glow(Palette.BULB))
	var bulb_count := 48
	for i in bulb_count:
		var a := TAU * i / bulb_count
		for z: float in [-DEPTH - 0.07, DEPTH + 0.07]:
			var b := _add(_wheel, Toon.sphere(0.05), _bulbs[i % 3], Vector3(cos(a) * radius, sin(a) * radius, z))
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for i in count:
		_build_car(i, count, brass)


func _build_car(i: int, count: int, brass: Material) -> void:
	var info: Dictionary = Levels.LIST[i]
	var playable := Engine.is_editor_hint() or (Levels.is_available(i) and Levels.is_unlocked(i))
	_playable.append(playable)
	var a := TAU * i / count - PI / 2.0
	var pin := Vector3(cos(a), sin(a), 0) * radius
	var pin_mesh := _add(_wheel, Toon.cylinder(0.05, 0.05, DEPTH * 2.0), brass, pin)
	pin_mesh.rotation.x = PI / 2.0

	var car := Node3D.new()
	car.position = pin
	_wheel.add_child(car)
	_cars.append(car)
	var color: Color = info["color"] if playable else UiStyle.MUTED
	var body := Toon.make(color)
	var trim := Toon.make(Palette.CREAM if playable else UiStyle.MUTED.lightened(0.15))
	for x: float in [-1.0, 1.0]:
		_add(car, Toon.cylinder(0.025, 0.025, HANG - 0.1), brass, Vector3(x * CAR.x * 0.42, -(HANG - 0.1) * 0.5, 0))
	_add(car, Toon.rounded_box(Vector3(CAR.x + 0.16, 0.1, CAR.z + 0.12), 0.04), body, Vector3(0, -0.12, 0))
	_add(car, Toon.rounded_box(Vector3(CAR.x, CAR.y, CAR.z), 0.06), body, Vector3(0, -HANG, 0))
	_add(car, Toon.box(Vector3(CAR.x + 0.02, 0.08, CAR.z + 0.02)), trim, Vector3(0, -HANG + CAR.y * 0.18, 0))
	# The window opening under the roof, dark inside.
	_add(car, Toon.box(Vector3(CAR.x - 0.12, 0.2, CAR.z + 0.03)), Toon.make(Palette.INK), Vector3(0, -0.3, 0))
	var lamp := Toon.glow(Palette.BULB)
	_car_lamps.append(lamp)
	var bulb := _add(car, Toon.sphere(0.07), lamp, Vector3(0, -0.02, 0))
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var number := Label3D.new()
	number.text = str(i + 1)
	number.font = UiStyle.font()
	number.font_size = 96
	number.pixel_size = 0.0034
	number.modulate = Palette.CREAM if playable else UiStyle.DIM
	number.outline_modulate = Palette.INK
	number.outline_size = 16
	number.shaded = false
	number.position = Vector3(0, -HANG - 0.02, CAR.z * 0.5 + 0.012)
	car.add_child(number)


## A square beam from `a` to `b`.
func _beam(parent: Node3D, a: Vector3, b: Vector3, thick: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Toon.box(Vector3(thick, thick, a.distance_to(b)))
	m.material_override = mat
	var dir := b - a
	var up := Vector3.FORWARD if absf(dir.normalized().dot(Vector3.UP)) > 0.99 else Vector3.UP
	m.transform = Transform3D(Basis.looking_at(dir, up), (a + b) * 0.5)
	parent.add_child(m)
	if parent == self:
		_generated.append(m)
	return m


func _add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	if parent == self:
		_generated.append(m)
	return m
