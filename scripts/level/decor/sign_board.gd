@tool
extends StaticBody3D
## A painted carnival sign on two posts, edged with bulbs that pulse in
## turn. The text faces +Z. The posts and board are solid. The node's origin
## is between the feet of the posts.

@export var text := "THE STORMFAIR":
	set(value):
		text = value
		_queue_rebuild()
@export var width := 3.0:
	set(value):
		width = value
		_queue_rebuild()
@export var board_height := 0.9:
	set(value):
		board_height = value
		_queue_rebuild()
@export var post_height := 1.6:
	set(value):
		post_height = value
		_queue_rebuild()
@export var board_color := Palette.RED:
	set(value):
		board_color = value
		_queue_rebuild()

## How lit the sign is, 0 to 1: the lobby fades it up when it opens. Levels
## leave it at 1.
var power := 1.0

const DARK_BULB := Color(0.22, 0.17, 0.15)
const DARK_TEXT := Color(0.45, 0.4, 0.42)

var _bulbs: Array[StandardMaterial3D] = []
var _label: Label3D
var _generated: Array[Node] = []
var _pending := false
var _time := 0.0


func _ready() -> void:
	_rebuild()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _bulbs.is_empty():
		return
	_time += delta
	# A soft pulse that runs round the three sets of bulbs. Switching them
	# hard on and off read as flicker.
	for i in _bulbs.size():
		var dim := 0.5 + 0.5 * sin(TAU * (_time * 0.6 - float(i) / 3.0))
		_bulbs[i].albedo_color = Palette.BULB.darkened(0.4 * dim).lerp(DARK_BULB, 1.0 - power)
	if _label:
		_label.modulate = Palette.CREAM.lerp(DARK_TEXT, 1.0 - power)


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
	_bulbs.clear()
	var wood := Toon.make_surface(Palette.WOOD_DARK)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var mid_y := post_height + board_height * 0.5
	for x: float in [-1.0, 1.0]:
		_add(Toon.box(Vector3(0.14, post_height + board_height, 0.14)), wood, Vector3(x * width * 0.42, (post_height + board_height) * 0.5, -0.06))
	_add(Toon.rounded_box(Vector3(width, board_height, 0.1), 0.04), Toon.make_surface(board_color), Vector3(0, mid_y, 0))
	_add(Toon.box(Vector3(width + 0.08, 0.07, 0.13)), brass, Vector3(0, mid_y + board_height * 0.5, 0))
	_add(Toon.box(Vector3(width + 0.08, 0.07, 0.13)), brass, Vector3(0, mid_y - board_height * 0.5, 0))
	# Three bulb materials, so the pulse is three colour changes a frame.
	for i in 3:
		_bulbs.append(Toon.glow(Palette.BULB))
	var count := maxi(4, int(width / 0.3))
	for i in count:
		var x := (i + 0.5) / count * width - width * 0.5
		for y: float in [0.5, -0.5]:
			var b := _add(Toon.sphere(0.045), _bulbs[i % 3], Vector3(x, mid_y + y * board_height, 0.08))
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := Label3D.new()
	label.text = text
	label.font = UiStyle.font()
	label.font_size = 96
	# Letters a little over half the board's height, smaller if the text
	# would run past the edges.
	var text_width := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	label.pixel_size = minf(board_height * 0.55 / 96.0, width * 0.88 / maxf(text_width, 1.0))
	label.modulate = Palette.CREAM
	label.outline_modulate = Palette.INK
	label.outline_size = 14
	label.position = Vector3(0, mid_y, 0.056)
	label.width = width / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.shaded = false
	add_child(label)
	_generated.append(label)
	_label = label

	# Posts and board only, so a wide sign can stand over a path as an arch.
	for x: float in [-1.0, 1.0]:
		_box_shape(Vector3(0.2, post_height + board_height, 0.2), Vector3(x * width * 0.42, (post_height + board_height) * 0.5, -0.06))
	_box_shape(Vector3(width, board_height, 0.2), Vector3(0, mid_y, 0))


func _box_shape(box_size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	cs.shape = shape
	cs.position = pos
	add_child(cs)
	_generated.append(cs)


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
	return mi
