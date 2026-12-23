@tool
class_name PopupGhost
extends Node3D
## A plywood ghost from the ghost train, hinged at its foot. It lies flat in
## the floor, rattles its box, then springs up for `up_time` seconds every
## `period`, and the character you control that it catches standing over it
## is knocked away. Raff's punch flattens it for KO_TIME, and so does Bud's
## bark, once he has his speaker. Its eyes glow, so it shows in the dark.
## deactivate() lays it flat for good, as the ghost organ's part does to the
## ghosts it was driving.
## The node's origin is the hinge; the ghost faces +Z when up.

@export var period := 3.5
@export var up_time := 1.4
@export var phase := 0.0
@export var sheet_color := Palette.CREAM:
	set(value):
		sheet_color = value
		_queue_rebuild()

const HEIGHT := 1.9
const REACH := 0.95
const KO_TIME := 5.0
const RISE_TIME := 0.16
const WARN := 0.4

var up := false
## Raff's punch only finds it while it's up.
var punch_radius: float:
	get:
		return 1.2 if up else 0.0

var _time := 0.0
var _ko := 0.0
var _generated: Array[Node] = []
var _pending := false
var _sheet: Node3D
var _lid: Node3D
var _eyes: StandardMaterial3D
var _tween: Tween
var _warned := false


func _enter_tree() -> void:
	add_to_group("punchable")
	add_to_group("barkable")


func _ready() -> void:
	_rebuild()


func punch_target() -> Vector3:
	return global_position + Vector3.UP * 1.0


func punched(_by: Node3D) -> void:
	_knock_flat()


func bark_target() -> Vector3:
	return global_position + Vector3.UP * (1.0 if up else 0.2)


func barked(_by: Node3D) -> void:
	if up:
		_knock_flat()
	else:
		_ko = maxf(_ko, KO_TIME)


func _knock_flat() -> void:
	_ko = maxf(_ko, KO_TIME)
	_set_up(false)
	Sfx.play_at("smash", global_position, 22.0, 1.3)
	Fx.dust(self, global_position + Vector3.UP * 0.1, 10)
	Fx.sparkle(self, global_position + Vector3.UP * 0.4, Palette.BULB, 10)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _sheet == null:
		return
	_time += delta
	if _ko > 0.0:
		_ko -= delta
		_eyes.albedo_color = Palette.SIGNAL * 0.25
		return
	var c := fposmod(_time + phase, period)
	var want := c >= period - up_time
	var warn := not want and c >= period - up_time - WARN
	if warn:
		_lid.position.y = 0.1 + absf(sin(_time * 40.0)) * 0.03
		if not _warned:
			_warned = true
			Sfx.play_at("clank", global_position, 16.0, 1.9)
	else:
		_lid.position.y = 0.1
		_warned = false
	if want != up:
		_set_up(want)
		if want:
			Sfx.play_at("boo", global_position + Vector3.UP, 22.0)
	_eyes.albedo_color = Palette.SIGNAL * (1.0 if up else 0.4)
	if up:
		_sheet.rotation.z = sin(_time * 7.0) * 0.06
		for body in get_tree().get_nodes_in_group("characters"):
			var ch := body as PlayableCharacter
			if _catches(ch.global_position):
				ch.take_hit(global_position - global_basis.z * 0.5)


## Lays it flat and keeps it there. At once if `instant` (a level loaded
## with the part already found).
func deactivate(instant: bool = false) -> void:
	_ko = INF
	if instant:
		up = false
		if _tween:
			_tween.kill()
		if _sheet != null:
			_sheet.rotation.x = -PI / 2
	elif up:
		_set_up(false)


## Whether a character at `pos` is standing where the ghost springs up.
func _catches(pos: Vector3) -> bool:
	var local := to_local(pos)
	return absf(local.x) < REACH and local.z > -REACH and local.z < REACH and local.y > -0.4 and local.y < HEIGHT


func _set_up(on: bool) -> void:
	up = on
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var target := 0.0 if on else -PI / 2
	_tween.tween_property(_sheet, "rotation:x", target, RISE_TIME if on else 0.3) \
			.set_trans(Tween.TRANS_BACK if on else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if on:
		Fx.dust(self, global_position + Vector3.UP * 0.1, 6)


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
	var box := Toon.make(Palette.INDIGO)
	var trim := Toon.make(Palette.SIGNAL)
	_keep(_mesh(Toon.rounded_box(Vector3(1.5, 0.12, 0.5), 0.03, 2), box, Vector3(0, 0.05, -0.05)))
	_lid = Node3D.new()
	_lid.position.y = 0.1
	_keep(_lid)
	_lid.add_child(_mesh(Toon.box(Vector3(1.4, 0.03, 0.42)), trim, Vector3(0, 0, -0.05)))
	_sheet = Node3D.new()
	_sheet.rotation.x = -PI / 2
	_keep(_sheet)
	# The cut-out: a domed head, a body that widens to a wavy hem, and two
	# little arms up in a "boo".
	var ply := Toon.make(sheet_color)
	ply.set_shader_parameter("rim_strength", 0.15)
	var board := Vector3(1.0, 1.0, 0.07)
	_sheet.add_child(_mesh(Toon.cylinder(0.55, 0.55, 0.07), ply, Vector3(0, HEIGHT - 0.55, 0), Vector3.ONE, Vector3(PI / 2, 0, 0)))
	_sheet.add_child(_mesh(Toon.box(board), ply, Vector3(0, 0.85, 0), Vector3(1.1, 1.1, 1.0)))
	for i in 3:
		_sheet.add_child(_mesh(Toon.cylinder(0.19, 0.19, 0.07), ply, Vector3(-0.37 + i * 0.37, 0.3, 0), Vector3.ONE, Vector3(PI / 2, 0, 0)))
	for side: float in [-1.0, 1.0]:
		_sheet.add_child(_mesh(Toon.rounded_box(Vector3(0.22, 0.5, 0.07), 0.08, 2), ply, Vector3(side * 0.66, 1.25, 0), Vector3.ONE, Vector3(0, 0, side * 0.6)))
	_eyes = Toon.glow(Palette.SIGNAL * 0.4)
	for side: float in [-1.0, 1.0]:
		var eye := _mesh(Toon.sphere(0.11), _eyes, Vector3(side * 0.2, HEIGHT - 0.5, 0.04), Vector3(1.0, 1.3, 0.4))
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sheet.add_child(eye)
	var mouth := _mesh(Toon.sphere(0.13), Toon.glow(Palette.SIGNAL * 0.5), Vector3(0, HEIGHT - 0.85, 0.04), Vector3(0.8, 1.1, 0.3))
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.add_child(mouth)
	# The hinge and a spring at its back.
	_sheet.add_child(_mesh(Toon.cylinder(0.04, 0.04, 1.2), Toon.world_metal(Palette.IRON), Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2)))


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.scale = scl
	m.rotation = rot
	return m


func _keep(n: Node) -> void:
	add_child(n)
	_generated.append(n)
