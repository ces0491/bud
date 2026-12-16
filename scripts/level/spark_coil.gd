@tool
class_name SparkCoil
extends StaticBody3D
## A sideshow spark coil: a copper-wound post on a painted drum with a
## brass ball on top. A ring painted on the floor marks how far it reaches.
## It charges for `charge` seconds (the ball and ring brighten and it
## crackles), then throws bolts to the floor for `discharge` seconds, and the
## character you control inside the ring is knocked away. The post is solid.
## The node's origin is the foot of the drum.

@export var radius := 2.4:
	set(value):
		radius = value
		_queue_rebuild()
@export var period := 4.0
@export var charge := 1.1
@export var discharge := 0.6
@export var phase := 0.0

enum State { IDLE, CHARGE, DISCHARGE }

const BALL_HEIGHT := 2.25
const BOLT := Color(0.75, 0.95, 1.0)

var state := State.IDLE

var _time := 0.0
var _generated: Array[Node] = []
var _pending := false
var _ball: StandardMaterial3D
var _ring: StandardMaterial3D
var _bolts: Node3D
var _bolt_mat: StandardMaterial3D
var _bolt_timer := 0.0
var _spark_timer := 0.0


func _ready() -> void:
	_rebuild()


func state_at(t: float) -> State:
	var c := fposmod(t + phase, period)
	if c >= period - discharge:
		return State.DISCHARGE
	if c >= period - discharge - charge:
		return State.CHARGE
	return State.IDLE


## Whether `pos` is inside the ring the bolts reach.
func reaches(pos: Vector3) -> bool:
	var d := pos - global_position
	var dy := d.y
	d.y = 0.0
	return d.length() <= radius and dy > -0.5 and dy < BALL_HEIGHT


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _ball == null:
		return
	_time += delta
	var was := state
	state = state_at(_time)
	var top := global_position + Vector3.UP * BALL_HEIGHT
	if state != was:
		if state == State.CHARGE:
			Sfx.play_at("crackle", top)
		elif state == State.DISCHARGE:
			Sfx.play_at("arc", top)
			Fx.ring_pop(self, global_position + Vector3.UP * 0.06, BOLT, radius * 2.0)
			_bolt_timer = 0.0
	var level := 0.2
	if state == State.CHARGE:
		var c := fposmod(_time + phase, period) - (period - discharge - charge)
		level = 0.25 + 0.75 * (c / charge)
		_spark_timer -= delta
		if _spark_timer <= 0.0:
			_spark_timer = 0.15
			Fx.sparkle(self, top, BOLT, 3)
	elif state == State.DISCHARGE:
		level = 1.0
	_ball.albedo_color = Color(BOLT * (0.3 + 0.9 * level), 1.0)
	_ring.albedo_color = Color(BOLT * (0.15 + 0.6 * level), 0.35 + 0.5 * level)

	_bolts.visible = state == State.DISCHARGE
	if state == State.DISCHARGE:
		_bolt_timer -= delta
		if _bolt_timer <= 0.0:
			_bolt_timer = 0.12
			_draw_bolts()
		for body in get_tree().get_nodes_in_group("characters"):
			var c := body as PlayableCharacter
			if reaches(c.global_position):
				c.take_hit(global_position)


## Five jagged bolts from the ball to points on the floor inside the ring.
func _draw_bolts() -> void:
	for child in _bolts.get_children():
		child.queue_free()
	var from := Vector3.UP * BALL_HEIGHT
	for i in 5:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 5.0
		var r := radius * randf_range(0.55, 0.95)
		var to := Vector3(cos(a) * r, 0.05, sin(a) * r)
		var last := from
		var steps := 6
		for k in range(1, steps + 1):
			var u := float(k) / steps
			var p := from.lerp(to, u)
			if k < steps:
				p += Vector3(randf_range(-0.25, 0.25), randf_range(-0.15, 0.15), randf_range(-0.25, 0.25))
			_bolts.add_child(_segment(last, p))
			last = p


func _segment(a: Vector3, b: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Toon.box(Vector3(0.04, 0.04, a.distance_to(b)))
	m.material_override = _bolt_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir := b - a
	var up := Vector3.RIGHT if dir.cross(Vector3.UP).is_zero_approx() else Vector3.UP
	m.transform = Transform3D(Basis.looking_at(dir, up), (a + b) * 0.5)
	return m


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
	var copper := Toon.world_metal(Color(0.78, 0.42, 0.24), 0.8)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	_add(Toon.rounded_cylinder(0.5, 0.45, 0.06), Toon.make(Palette.RED), Vector3(0, 0.225, 0))
	_add(Toon.cylinder(0.52, 0.52, 0.06), brass, Vector3(0, 0.46, 0))
	_add(Toon.cylinder(0.16, 0.2, 1.4), Toon.make(Palette.CREAM), Vector3(0, 1.2, 0))
	for i in 9:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.17
		torus.outer_radius = 0.24
		ring.mesh = torus
		ring.material_override = copper
		ring.position = Vector3(0, 0.62 + i * 0.14, 0)
		_keep(ring)
	_add(Toon.cylinder(0.05, 0.07, 0.22), brass, Vector3(0, 2.0, 0))
	_ball = Toon.glow(BOLT * 0.3)
	var ball := _add(Toon.sphere(0.26), _ball, Vector3(0, BALL_HEIGHT, 0))
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The reach, painted on the floor as a thin glowing ring.
	_ring = Toon.glow(BOLT * 0.15, 0.35)
	var mark := MeshInstance3D.new()
	var torus2 := TorusMesh.new()
	torus2.inner_radius = radius - 0.06
	torus2.outer_radius = radius + 0.06
	torus2.rings = 64
	mark.mesh = torus2
	mark.material_override = _ring
	mark.scale = Vector3(1.0, 0.15, 1.0)
	mark.position.y = 0.04
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_keep(mark)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.45
	shape.height = 2.4
	cs.shape = shape
	cs.position.y = 1.2
	_keep(cs)
	_bolts = Node3D.new()
	_bolts.visible = false
	_keep(_bolts)
	_bolt_mat = Toon.glow(BOLT)


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	_keep(m)
	return m


func _keep(n: Node) -> void:
	add_child(n)
	_generated.append(n)
