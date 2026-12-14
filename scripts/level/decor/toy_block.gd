@tool
extends Node3D
## Floating toy alphabet block with a letter panel on every face.
## Faces cycle through the characters in `letters`.

@export var letters := "ABC":
	set(value):
		letters = value
		_queue_rebuild()
@export var block_color := Color(1.0, 0.5, 0.6):
	set(value):
		block_color = value
		_queue_rebuild()
@export var size := 1.2:
	set(value):
		size = value
		_queue_rebuild()
@export var spin_speed := 0.35
@export var bob := 0.4

var _generated: Array[Node] = []
var _pending := false
var _origin := Vector3.ZERO
var _base_rotation := Vector3.ZERO
var _time := 0.0


func _ready() -> void:
	_origin = position
	_base_rotation = rotation
	_time = randf() * TAU
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	position = _origin + Vector3(0, sin(_time * 0.8) * bob, 0)
	rotation = _base_rotation + Vector3(sin(_time * 0.4) * 0.3, _time * spin_speed, sin(_time * 0.3) * 0.2)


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

	var body := MeshInstance3D.new()
	body.mesh = Toon.rounded_box(Vector3.ONE * size, size * 0.14)
	body.material_override = Toon.make(block_color, 0.05, 0.3, 0.7)
	_add(body)

	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Arial Rounded MT Bold", "Avenir Next", "Helvetica Neue", "sans-serif"])
	font.font_weight = 900
	var panel_mat := Toon.make(Color(1.0, 0.98, 0.94), 0.05, 0.2, 0.5)
	var panel_mesh := Toon.rounded_box(Vector3(size * 0.74, size * 0.74, size * 0.05), size * 0.06, 3)
	var letter_color := block_color.darkened(0.15)
	var normals: Array[Vector3] = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]
	for i in normals.size():
		var n := normals[i]
		var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
		var face_basis := Basis.looking_at(-n, up)
		var panel := MeshInstance3D.new()
		panel.mesh = panel_mesh
		panel.material_override = panel_mat
		panel.basis = face_basis
		panel.position = n * (size * 0.5)
		_add(panel)
		var label := Label3D.new()
		label.text = letters[i % letters.length()] if letters.length() > 0 else ""
		label.font = font
		label.font_size = int(size * 0.55 / 0.005)
		label.pixel_size = 0.005
		label.modulate = letter_color
		label.outline_size = 0
		label.double_sided = false
		label.basis = face_basis
		label.position = n * (size * 0.5 + 0.03)
		_add(label)


func _add(n: Node) -> void:
	add_child(n)
	_generated.append(n)
