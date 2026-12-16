@tool
extends Node3D
## A sagging string of carnival bulbs, with pennants if `pennants` is on,
## from this node to `end` (a local offset). A slow wave of light runs
## along the bulbs, fading rather than switching so it doesn't flicker.
## Decorative only, so hang them above head height or off the path.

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

const WIRE_SEGMENTS := 12

var _bulbs: MultiMesh
var _count := 0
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
	var wire := Toon.make_surface(Color(0.08, 0.08, 0.1))
	for i in WIRE_SEGMENTS:
		var a := _at(float(i) / WIRE_SEGMENTS)
		var b := _at(float(i + 1) / WIRE_SEGMENTS)
		var mi := MeshInstance3D.new()
		mi.mesh = Toon.cylinder(0.012, 0.012, a.distance_to(b) + 0.01)
		mi.material_override = wire
		mi.position = (a + b) * 0.5
		mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(mi)

	_count = maxi(2, int(end.length() / spacing))
	_bulbs = MultiMesh.new()
	_bulbs.transform_format = MultiMesh.TRANSFORM_3D
	_bulbs.use_colors = true
	_bulbs.mesh = Toon.sphere(0.055)
	_bulbs.instance_count = _count
	for i in _count:
		var t := (i + 0.5) / _count
		_bulbs.set_instance_transform(i, Transform3D(Basis.IDENTITY, _at(t) + Vector3.DOWN * 0.06))
		_bulbs.set_instance_color(i, colors[i % colors.size()])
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
	var flags := MultiMesh.new()
	flags.transform_format = MultiMesh.TRANSFORM_3D
	flags.use_colors = true
	flags.mesh = Toon.cylinder(0.0, 0.16, 0.3)
	flags.instance_count = _count
	var flag_colors: Array[Color] = [Palette.RED, Palette.CREAM, Palette.TEAL, Palette.SIGNAL]
	# Each pennant is a flattened cone, point down, in the vertical plane
	# that holds the wire.
	var flat := Vector3(end.x, 0, end.z)
	var x_axis := flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT
	var basis := Basis(x_axis, Vector3.DOWN, x_axis.cross(Vector3.DOWN)) * Basis.from_scale(Vector3(1.0, 1.0, 0.12))
	for i in _count:
		var t := (i + 0.5) / _count
		flags.set_instance_transform(i, Transform3D(basis, _at(t + 0.5 / _count) + Vector3.DOWN * 0.18))
		flags.set_instance_color(i, flag_colors[i % flag_colors.size()])
	var flag_mmi := MultiMeshInstance3D.new()
	flag_mmi.multimesh = flags
	flag_mmi.material_override = Toon.make_surface(Color.WHITE)
	flag_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(flag_mmi)


func _add(n: Node) -> void:
	add_child(n)
	_generated.append(n)
