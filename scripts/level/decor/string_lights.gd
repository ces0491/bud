@tool
extends Node3D
## A sagging string of carnival bulbs, with pennants if `pennants` is on,
## from this node to `end` (a local offset). A slow wave of light runs
## along the bulbs, fading rather than switching so it doesn't flicker.
## Decorative only, so hang them above head height or off the path.
##
## Strings have no collision, so the camera can end up in one. Bulbs, wire
## and pennants nearer the camera than CLEAR_FAR shrink as it closes in, and
## are gone inside CLEAR_NEAR, so they can't fill the screen.

@export var end := Vector3(6, 0, 0):
	set(value):
		end = value
		_queue_rebuild()
@export var sag := 0.6:
	set(value):
		sag = value
		_queue_rebuild()
@export var spacing := 0.5:
	set(value):
		spacing = value
		_queue_rebuild()
@export var pennants := false:
	set(value):
		pennants = value
		_queue_rebuild()
@export var colors: Array[Color] = [Palette.BULB, Palette.BULB, Palette.NEON_PINK]

## The wire is drawn in straight pieces, one per bulb, and at least this many.
const WIRE_SEGMENTS := 12
const CLEAR_NEAR := 0.5
const CLEAR_FAR := 1.5

var _bulbs: MultiMesh
var _flags: MultiMesh
var _wire: MultiMesh
var _count := 0
## Where each bulb, pennant and piece of wire sits (a piece by its middle,
## which is over its bulb once there's a piece per bulb), the pennants' turn,
## each piece's turn and stretch, and a box round the lot, all in this node's
## space.
var _bulb_at := PackedVector3Array()
var _flag_at := PackedVector3Array()
var _flag_basis := Basis.IDENTITY
var _wire_at := PackedVector3Array()
var _wire_basis: Array[Basis] = []
var _bounds := AABB()
## Whether anything is shrunk at the moment.
var _cleared := false
var _generated: Array[Node] = []
var _pending := false
var _time := 0.0


func _ready() -> void:
	_rebuild()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _bulbs == null:
		return
	_time += delta
	for i in _count:
		var c := colors[i % colors.size()]
		var dim := 0.5 + 0.5 * sin(TAU * (float(i) / 8.0 - _time * 0.4))
		_bulbs.set_instance_color(i, c.darkened(0.4 * dim))
	_clear_camera()


## Shrinks whatever is near the camera, and puts it back once the camera has
## moved away.
func _clear_camera() -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := to_local(cam.global_position) if cam != null else Vector3.ZERO
	var near := cam != null and _bounds.grow(CLEAR_FAR).has_point(eye)
	if not near and not _cleared:
		return
	_cleared = near
	for i in _count:
		var k := _clearance(eye.distance_to(_bulb_at[i])) if near else 1.0
		_bulbs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * k), _bulb_at[i]))
		if _flags != null:
			k = _clearance(eye.distance_to(_flag_at[i])) if near else 1.0
			_flags.set_instance_transform(i, Transform3D(_flag_basis * Basis.from_scale(Vector3.ONE * k), _flag_at[i]))
	for i in _wire_at.size():
		var k := _clearance(eye.distance_to(_wire_at[i])) if near else 1.0
		_wire.set_instance_transform(i, Transform3D(_wire_basis[i] * Basis.from_scale(Vector3(k, 1.0, k)), _wire_at[i]))


## How much of its size something keeps at `d` metres from the camera.
func _clearance(d: float) -> float:
	return clampf((d - CLEAR_NEAR) / (CLEAR_FAR - CLEAR_NEAR), 0.0, 1.0)


func _queue_rebuild() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	_rebuild.call_deferred()


## A point along the wire, t from 0 at this node to 1 at `end`.
func _at(t: float) -> Vector3:
	return end * t + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)


func _rebuild() -> void:
	_pending = false
	for n in _generated:
		if is_instance_valid(n):
			n.queue_free()
	_generated.clear()
	_flags = null
	_bulb_at.clear()
	_flag_at.clear()
	_wire_at.clear()
	_wire_basis.clear()
	_bounds = AABB(_at(0.0), Vector3.ZERO)
	_cleared = false
	_count = maxi(2, int(end.length() / spacing))
	var pieces := maxi(WIRE_SEGMENTS, _count)
	_wire = MultiMesh.new()
	_wire.transform_format = MultiMesh.TRANSFORM_3D
	_wire.mesh = Toon.cylinder(0.012, 0.012, 1.0)
	_wire.instance_count = pieces
	for i in pieces:
		var a := _at(float(i) / pieces)
		var b := _at(float(i + 1) / pieces)
		_wire_at.append((a + b) * 0.5)
		_wire_basis.append(Basis(Quaternion(Vector3.UP, (b - a).normalized()))
				* Basis.from_scale(Vector3(1.0, a.distance_to(b) + 0.01, 1.0)))
		_wire.set_instance_transform(i, Transform3D(_wire_basis[i], _wire_at[i]))
		_bounds = _bounds.expand(b)
	var wire := MultiMeshInstance3D.new()
	wire.multimesh = _wire
	wire.material_override = Toon.make_surface(Color(0.08, 0.08, 0.1))
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(wire)

	_bulbs = MultiMesh.new()
	_bulbs.transform_format = MultiMesh.TRANSFORM_3D
	_bulbs.use_colors = true
	_bulbs.mesh = Toon.sphere(0.055)
	_bulbs.instance_count = _count
	for i in _count:
		var t := (i + 0.5) / _count
		_bulb_at.append(_at(t) + Vector3.DOWN * 0.06)
		_bulbs.set_instance_transform(i, Transform3D(Basis.IDENTITY, _bulb_at[i]))
		_bulbs.set_instance_color(i, colors[i % colors.size()])
		_bounds = _bounds.expand(_bulb_at[i])
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _bulbs
	mmi.material_override = glow
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(mmi)

	if not pennants:
		return
	_flags = MultiMesh.new()
	_flags.transform_format = MultiMesh.TRANSFORM_3D
	_flags.use_colors = true
	_flags.mesh = Toon.cylinder(0.0, 0.16, 0.3)
	_flags.instance_count = _count
	var flag_colors: Array[Color] = [Palette.RED, Palette.CREAM, Palette.TEAL, Palette.SIGNAL]
	# Each pennant is a flattened cone, point down, in the vertical plane
	# that holds the wire.
	var flat := Vector3(end.x, 0, end.z)
	var x_axis := flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT
	_flag_basis = Basis(x_axis, Vector3.DOWN, x_axis.cross(Vector3.DOWN)) * Basis.from_scale(Vector3(1.0, 1.0, 0.12))
	for i in _count:
		var t := (i + 0.5) / _count
		_flag_at.append(_at(t + 0.5 / _count) + Vector3.DOWN * 0.18)
		_flags.set_instance_transform(i, Transform3D(_flag_basis, _flag_at[i]))
		_flags.set_instance_color(i, flag_colors[i % flag_colors.size()])
		_bounds = _bounds.expand(_flag_at[i])
	var flag_mmi := MultiMeshInstance3D.new()
	flag_mmi.multimesh = _flags
	flag_mmi.material_override = Toon.make_surface(Color.WHITE)
	flag_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(flag_mmi)


func _add(n: Node) -> void:
	add_child(n)
	_generated.append(n)
