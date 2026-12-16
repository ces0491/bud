@tool
class_name Carousel
extends AnimatableBody3D
## The Midway's carousel: a turning deck of painted horses round a mirrored
## drum, with a ring of striped valance and bulbs on the horse poles. It's
## open over the middle so the camera can see whoever is on the drum.
## Characters ride the deck and can climb onto the drum; nothing else on it is
## solid. deactivate() winds it down to a stop.
## The node's origin is the centre of the ground under it.

@export var radius := 4.5:
	set(value):
		radius = value
		_queue_rebuild()
@export var deck_height := 0.6:
	set(value):
		deck_height = value
		_queue_rebuild()
## Height of the drum above the deck. Its top is where the ride's works sit.
@export var drum_height := 2.2:
	set(value):
		drum_height = value
		_queue_rebuild()
@export var spin_speed := 0.55
@export var horses := 6:
	set(value):
		horses = value
		_queue_rebuild()

const DRUM_RADIUS := 0.95
## How high the valance ring sits above the deck.
const RING_HEIGHT := 4.2
## Seconds the carousel takes to wind down after deactivate().
const STOP_TIME := 3.0

var _speed := 0.0
var _time := 0.0
var _horse_nodes: Array[Node3D] = []
var _generated: Array[Node] = []
var _pending := false
var _bulbs: Array[StandardMaterial3D] = []


func _ready() -> void:
	_speed = spin_speed
	_rebuild()


func _queue_rebuild() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	_rebuild.call_deferred()


## Top of the drum, relative to the origin: where the ride's works are.
func drum_top() -> float:
	return deck_height + drum_height


## Winds the ride down to a stop, or stops it at once if `instant`.
func deactivate(instant: bool = false) -> void:
	if instant:
		_speed = 0.0
		_set_bulbs(0.25)
		return
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(self, "_speed", 0.0, STOP_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(_set_bulbs, 1.0, 0.25, 0.6)
	Sfx.play("unplug", 0.6, 0.0, 0.0)


func is_running() -> bool:
	return _speed > 0.001


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	rotation.y += _speed * delta
	# The horses rise and fall in turn while it goes round, and settle once it stops.
	var running := clampf(_speed / maxf(spin_speed, 0.01), 0.0, 1.0)
	_time += delta * running * 2.2
	for i in _horse_nodes.size():
		var h := _horse_nodes[i]
		var target := sin(_time + i * TAU / maxf(_horse_nodes.size(), 1.0) * 2.0) * 0.22 * running
		h.position.y = lerpf(h.position.y, deck_height + 1.0 + target, 1.0 - exp(-10.0 * delta))


func _set_bulbs(f: float) -> void:
	for m in _bulbs:
		m.albedo_color = Palette.BULB * f


func _rebuild() -> void:
	_pending = false
	for n in _generated:
		if is_instance_valid(n):
			n.queue_free()
	_generated.clear()
	_horse_nodes.clear()
	_bulbs.clear()

	var cream := Toon.make_surface(Palette.CREAM)
	var red := Toon.make_surface(Palette.RED)
	var teal := Toon.make_surface(Palette.TEAL)
	var wood := Toon.make_surface(Palette.WOOD)
	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	var iron := Toon.world_metal(Palette.IRON, 0.5)
	var mirror := Toon.make(Color(0.55, 0.75, 0.85), 0.25, 0.6, 0.9)

	# Deck: boards on a red skirt with a brass lip.
	_add(Toon.rounded_cylinder(radius, deck_height, 0.06, 48, 2), red, Vector3(0, deck_height * 0.5, 0))
	_add(Toon.cylinder(radius - 0.08, radius - 0.08, 0.05), wood, Vector3(0, deck_height + 0.01, 0))
	_add(Toon.cylinder(radius + 0.04, radius + 0.04, 0.06), brass, Vector3(0, deck_height - 0.02, 0))
	for i in 24:
		var a := TAU * i / 24.0
		var plank := _add(Toon.box(Vector3(0.04, 0.052, radius - 1.1)), Toon.make_surface(Palette.WOOD_DARK),
				Vector3(cos(a), 0, sin(a)) * (radius * 0.5 + 0.5) + Vector3.UP * (deck_height + 0.012))
		plank.rotation.y = -a + PI / 2

	# Drum: mirror panels between brass bands, bulbs round the top.
	var top := drum_top()
	_add(Toon.cylinder(DRUM_RADIUS, DRUM_RADIUS, drum_height), mirror, Vector3(0, deck_height + drum_height * 0.5, 0))
	for y: float in [deck_height + 0.12, deck_height + drum_height * 0.5, top - 0.12]:
		_add(Toon.cylinder(DRUM_RADIUS + 0.04, DRUM_RADIUS + 0.04, 0.12), brass, Vector3(0, y, 0))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var post := _add(Toon.box(Vector3(0.12, drum_height - 0.2, 0.06)), teal,
				Vector3(cos(a) * (DRUM_RADIUS + 0.02), deck_height + drum_height * 0.5, sin(a) * (DRUM_RADIUS + 0.02)))
		post.rotation.y = -a + PI / 2
	_add(Toon.rounded_cylinder(DRUM_RADIUS + 0.12, 0.14, 0.04, 36, 2), cream, Vector3(0, top + 0.07, 0))
	# The works on top: an iron gear lying flat, which the spring used to turn.
	var gear := _add(Toon.cylinder(0.5, 0.5, 0.1), iron, Vector3(0.0, top + 0.19, 0.0))
	gear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 10:
		var a := TAU * i / 10.0
		var tooth := _add(Toon.box(Vector3(0.16, 0.1, 0.12)), iron, Vector3(cos(a) * 0.56, top + 0.19, sin(a) * 0.56))
		tooth.rotation.y = -a

	# Ring of valance on the horse poles: stripes, scallops and bulbs.
	var ring_r := radius - 0.5
	var sides := 24
	var ring_y := deck_height + RING_HEIGHT
	for s in sides:
		var a0 := TAU * s / sides
		var a1 := TAU * (s + 1) / sides
		var mid := (a0 + a1) * 0.5
		var out := Vector3(cos(mid), 0, sin(mid))
		var p0 := Vector3(cos(a0), 0, sin(a0)) * ring_r
		var p1 := Vector3(cos(a1), 0, sin(a1)) * ring_r
		var mat := red if s % 2 == 0 else cream
		_add(_panel(p0 + Vector3.UP * ring_y, p1 + Vector3.UP * ring_y, p1 + Vector3.UP * (ring_y + 0.7),
				p0 + Vector3.UP * (ring_y + 0.7), out), mat)
		_add(_panel(p0 + Vector3.UP * ring_y, p1 + Vector3.UP * ring_y, p1 + Vector3.UP * (ring_y + 0.7),
				p0 + Vector3.UP * (ring_y + 0.7), -out), mat)
		var scallop := _add(Toon.sphere(0.13), cream if s % 2 == 0 else red, out * ring_r + Vector3.UP * (ring_y - 0.01))
		scallop.scale = Vector3(1.0, 0.45, 0.5)
		scallop.rotation.y = -mid
		var bulb_mat := Toon.glow(Palette.BULB)
		_bulbs.append(bulb_mat)
		var bulb := _add(Toon.sphere(0.06), bulb_mat, out * (ring_r + 0.05) + Vector3.UP * (ring_y + 0.72))
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := TorusMesh.new()
	rim.inner_radius = ring_r - 0.05
	rim.outer_radius = ring_r + 0.07
	rim.rings = 64
	rim.ring_segments = 8
	_add(rim, brass, Vector3(0, ring_y + 0.74, 0))

	# Horses on brass poles, facing the way the deck turns.
	var horse_r := radius - 1.4
	var coats: Array[Color] = [Palette.CREAM, Color(0.16, 0.15, 0.2), Palette.TEAL]
	for i in horses:
		var a := TAU * (i + 0.5) / horses
		var at := Vector3(cos(a), 0, sin(a)) * horse_r
		_add(Toon.cylinder(0.035, 0.035, ring_y - deck_height), brass, at + Vector3.UP * (deck_height + (ring_y - deck_height) * 0.5))
		var horse := Node3D.new()
		horse.position = at + Vector3.UP * (deck_height + 1.0)
		# Spinning positive about +Y carries a point at angle a towards a - PI/2,
		# so the horse faces along that tangent.
		var forward := Vector3(sin(a), 0, -cos(a))
		horse.basis = Basis.looking_at(forward, Vector3.UP)
		add_child(horse)
		_generated.append(horse)
		_horse_nodes.append(horse)
		_build_horse(horse, Toon.make_surface(coats[i % coats.size()]), red, brass, i)

	var cs := CollisionShape3D.new()
	var deck := CylinderShape3D.new()
	deck.radius = radius
	deck.height = deck_height
	cs.shape = deck
	cs.position.y = deck_height * 0.5
	add_child(cs)
	_generated.append(cs)
	var drum_cs := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = DRUM_RADIUS + 0.12
	drum.height = drum_height + 0.14
	drum_cs.shape = drum
	drum_cs.position.y = deck_height + drum.height * 0.5
	add_child(drum_cs)
	_generated.append(drum_cs)


## A painted horse mid-gallop, nose towards -Z of `horse`.
func _build_horse(horse: Node3D, coat: Material, saddle: Material, brass: Material, i: int) -> void:
	var dark := Toon.make_surface(Palette.INK)
	_child(horse, Toon.rounded_box(Vector3(0.34, 0.36, 0.86), 0.15, 3), coat, Vector3(0, 0, 0))
	var neck := _child(horse, Toon.rounded_box(Vector3(0.24, 0.5, 0.24), 0.1, 2), coat, Vector3(0, 0.26, -0.38))
	neck.rotation.x = -0.5
	var head := _child(horse, Toon.rounded_box(Vector3(0.22, 0.22, 0.42), 0.08, 2), coat, Vector3(0, 0.5, -0.56))
	head.rotation.x = 0.35
	_child(horse, Toon.box(Vector3(0.08, 0.24, 0.3)), dark, Vector3(0, 0.38, -0.28)).rotation.x = -0.5
	for side: float in [-1.0, 1.0]:
		_child(horse, Toon.sphere(0.03), dark, Vector3(side * 0.1, 0.56, -0.64))
	_child(horse, Toon.rounded_box(Vector3(0.38, 0.08, 0.36), 0.03, 2), saddle, Vector3(0, 0.2, 0.02))
	_child(horse, Toon.box(Vector3(0.4, 0.03, 0.06)), brass, Vector3(0, 0.12, 0.02))
	var tail := _child(horse, Toon.cylinder(0.02, 0.07, 0.36), dark, Vector3(0, 0.04, 0.5))
	tail.rotation.x = 0.9
	# Legs: front pair reaching forward, back pair kicked back.
	var reach := 0.7 if i % 2 == 0 else 0.5
	for leg in 4:
		var x := -0.11 if leg % 2 == 0 else 0.11
		var z := -0.3 if leg < 2 else 0.3
		var l := _child(horse, Toon.cylinder(0.045, 0.035, 0.46), coat, Vector3(x, -0.3, z))
		l.rotation.x = -reach if leg < 2 else reach
		var hoof := _child(horse, Toon.cylinder(0.045, 0.05, 0.06), dark, Vector3(x, -0.5, z + (-0.15 if leg < 2 else 0.15)))
		hoof.rotation.x = l.rotation.x


## A flat quad facing the `outward` side. Toon._tri() orders each triangle so
## it faces along its normal.
func _panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> ArrayMesh:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(outward) < 0.0:
		n = -n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Toon._tri(st, a, b, c, n, n, n)
	Toon._tri(st, a, c, d, n, n, n)
	return st.commit()


func _add(mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := _child(self, mesh, mat, pos)
	_generated.append(mi)
	return mi


func _child(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
