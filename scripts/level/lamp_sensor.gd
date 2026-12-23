@tool
class_name LampSensor
extends StaticBody3D
## A magic-lantern eye: a brass lens on a post with a painted sun round it.
## Only a beam from in front of it counts, so a puzzle can make the beam
## arrive from one side. When Bud's lamp beam rests on the lens for
## CHARGE_TIME it lights and calls
## activate() on every node in `targets`. With `latch` it stays lit;
## otherwise it goes dark, and calls deactivate(), once the beam has been
## off it for a moment.
## The node's origin is the foot of the post; the lens faces +Z.

@export var targets: Array[NodePath] = []
@export var latch := true
@export var lens_height := 0.75:
	set(value):
		lens_height = value
		_queue_rebuild()
@export var color := Palette.GLOW_TEAL

const CHARGE_TIME := 0.5
## How square on a beam has to arrive: the cosine of the widest angle off
## the lens's axis that still lights it (about 75 degrees).
const FRONT := 0.25
const LENS_RADIUS := 0.32

var lit := false

var _charge := 0.0
var _last_hit := -10
var _generated: Array[Node] = []
var _pending := false
var _lens: StandardMaterial3D
var _rays: Node3D
var _time := 0.0


func _enter_tree() -> void:
	add_to_group("lamp_sensors")


func _ready() -> void:
	_rebuild()


func lens_point() -> Vector3:
	return global_transform * Vector3(0, lens_height, 0.1)


## Whether a beam travelling along `direction` would light the lens.
func accepts(direction: Vector3) -> bool:
	var forward := global_basis.z
	forward.y = 0.0
	var d := Vector3(direction.x, 0.0, direction.z)
	return -d.normalized().dot(forward.normalized()) > FRONT


## The beam is on the lens this physics tick. LampBeam calls it.
func lamp_hit() -> void:
	_last_hit = Engine.get_physics_frames()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _lens == null:
		return
	_time += delta
	var on := Engine.get_physics_frames() - _last_hit <= 2
	if on:
		_charge = minf(_charge + delta, CHARGE_TIME)
	elif not (lit and latch):
		_charge = maxf(_charge - delta * 0.8, 0.0)
	if not lit and _charge >= CHARGE_TIME:
		_light_up()
	elif lit and not latch and _charge <= 0.0:
		_go_dark()
	var level := _charge / CHARGE_TIME
	_lens.albedo_color = Color(color * (0.25 + 0.95 * level), 1.0)
	_rays.visible = lit
	if lit:
		_rays.rotation.z = _time * 0.6
	elif on:
		_rays.visible = fmod(_time, 0.2) < 0.1


func _light_up() -> void:
	lit = true
	Sfx.play_at("reveal", lens_point())
	Fx.sparkle(self, lens_point(), color, 18)
	Fx.ring_pop(self, lens_point(), color, 1.6)
	for path in targets:
		var t := get_node_or_null(path)
		if t and t.has_method("activate"):
			t.activate()


func _go_dark() -> void:
	lit = false
	Sfx.play_at("pop", lens_point(), 18.0, 0.7)
	for path in targets:
		var t := get_node_or_null(path)
		if t and t.has_method("deactivate"):
			t.deactivate()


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
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var iron := Toon.world_metal(Palette.IRON)
	_add(Toon.rounded_cylinder(0.35, 0.12, 0.03), iron, Vector3(0, 0.06, 0), Vector3.ZERO)
	_add(Toon.cylinder(0.06, 0.07, lens_height), brass, Vector3(0, lens_height * 0.5, 0), Vector3.ZERO)
	var face := Vector3(PI / 2, 0, 0)
	# The painted sun behind the lens, its rays cut from board.
	var sun := Node3D.new()
	sun.position = Vector3(0, lens_height, 0)
	add_child(sun)
	_generated.append(sun)
	var paint := Toon.make(Palette.SIGNAL)
	var board := Toon.make(Palette.CREAM)
	_part(sun, Toon.cylinder(0.5, 0.5, 0.06), board, Vector3(0, 0, -0.04), face)
	for i in 12:
		var a := TAU * i / 12.0
		var ray := _part(sun, Toon.box(Vector3(0.1, 0.26, 0.05)), paint, Vector3(cos(a) * 0.6, sin(a) * 0.6, -0.04), Vector3.ZERO)
		ray.rotation.z = a - PI / 2
	_part(sun, Toon.cylinder(LENS_RADIUS + 0.06, LENS_RADIUS + 0.06, 0.12), brass, Vector3(0, 0, 0.03), face)
	_lens = Toon.glow(color * 0.25)
	var lens := _part(sun, Toon.cylinder(LENS_RADIUS, LENS_RADIUS, 0.04), _lens, Vector3(0, 0, 0.1), face)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Glowing rays that turn while it's lit.
	_rays = Node3D.new()
	_rays.position = Vector3(0, 0, 0.12)
	_rays.visible = false
	sun.add_child(_rays)
	var glow := Toon.glow(color, 0.8)
	for i in 8:
		var a := TAU * i / 8.0
		var r := _part(_rays, Toon.box(Vector3(0.05, 0.3, 0.01)), glow, Vector3(cos(a) * 0.95, sin(a) * 0.95, 0), Vector3.ZERO)
		r.rotation.z = a - PI / 2
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 1.1, 0.3)
	cs.shape = shape
	cs.position = Vector3(0, lens_height, 0)
	add_child(cs)
	_generated.append(cs)
	var post := CollisionShape3D.new()
	var post_shape := CylinderShape3D.new()
	post_shape.radius = 0.3
	post_shape.height = maxf(lens_height - 0.5, 0.1)
	post.shape = post_shape
	post.position.y = post_shape.height * 0.5
	add_child(post)
	_generated.append(post)


func _add(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	return _part(self, mesh, mat, pos, rot)


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	parent.add_child(m)
	if parent == self:
		_generated.append(m)
	return m
