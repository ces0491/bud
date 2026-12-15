extends Area3D
## Level goal: a signal-orange pennant on a brass pole, topped by a spinning
## brass star. Reaching it with the player-controlled character raises the
## pennant and emits `reached`. While `locked_hint` is set, reaching it shows
## that as a hint instead, until unlock().

signal reached(by: PlayableCharacter)

@export var flag_color := Palette.SIGNAL
@export var pole_height := 3.2

const SEGMENTS := 8
const SEGMENT_WIDTH := 0.14

var _flag_root: Node3D
var _segments: Array[Node3D] = []
var _star: Node3D
var _time := 0.0
var _done := false
var _wave := 0.6
var locked_hint := ""
var _hint_cooldown := 0.0


func _enter_tree() -> void:
	add_to_group("goal")


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.3
	shape.height = 2.5
	cs.shape = shape
	cs.position.y = 1.25
	add_child(cs)

	# Solid pole so you can't walk through it.
	var body := StaticBody3D.new()
	var pole_cs := CollisionShape3D.new()
	var pole_shape := CylinderShape3D.new()
	pole_shape.radius = 0.08
	pole_shape.height = pole_height
	pole_cs.shape = pole_shape
	pole_cs.position.y = pole_height * 0.5
	body.add_child(pole_cs)
	add_child(body)

	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	_mesh(Toon.rounded_cylinder(0.6, 0.1, 0.03), Toon.world_metal(Palette.IRON, 0.4), Vector3(0, 0.05, 0))
	_mesh(Toon.rounded_cylinder(0.42, 0.2, 0.06), Toon.world_metal(Palette.IRON.darkened(0.2), 0.4), Vector3(0, 0.2, 0))
	_mesh(Toon.cylinder(0.44, 0.44, 0.05), brass, Vector3(0, 0.3, 0))
	_mesh(Toon.cylinder(0.05, 0.07, pole_height), brass, Vector3(0, pole_height * 0.5, 0))
	_mesh(Toon.sphere(0.09), brass, Vector3(0, pole_height, 0))

	_star = Node3D.new()
	_star.position.y = pole_height + 0.35
	add_child(_star)
	var gold := Toon.make(Color(0.95, 0.72, 0.32), 0.35, 0.4, 1.2)
	gold.set_shader_parameter("gloss", 80.0)
	gold.set_shader_parameter("rim_color", Toon.SCENERY_RIM)
	var star_mesh := MeshInstance3D.new()
	star_mesh.mesh = Toon.star(0.3, 0.13, 0.1)
	star_mesh.material_override = gold
	_star.add_child(star_mesh)

	# Flag starts low on the pole and is raised when you arrive.
	_flag_root = Node3D.new()
	_flag_root.position = Vector3(0.07, 0.75, 0)
	add_child(_flag_root)
	var cloth := Toon.make(flag_color, 0.12, 0.25, 0.2)
	var stripe := Toon.make(Palette.CREAM, 0.08, 0.25, 0.2)
	for i in SEGMENTS:
		var seg := Node3D.new()
		_flag_root.add_child(seg)
		var mi := MeshInstance3D.new()
		mi.mesh = Toon.rounded_box(Vector3(SEGMENT_WIDTH + 0.01, 0.6, 0.04), 0.015, 2)
		mi.material_override = stripe if i % 3 == 1 else cloth
		seg.add_child(mi)
		_segments.append(seg)

	body_entered.connect(_on_body_entered)


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


func unlock() -> void:
	locked_hint = ""
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func _physics_process(delta: float) -> void:
	_time += delta
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	_star.rotation.y += (4.0 if _done else 1.5) * delta
	_star.position.y = pole_height + 0.35 + sin(_time * 2.0) * 0.06
	for i in _segments.size():
		var f := float(i + 1) / SEGMENTS
		var seg := _segments[i]
		seg.position = Vector3(SEGMENT_WIDTH * 0.5 + i * SEGMENT_WIDTH, sin(_time * 3.0 - i * 0.5) * 0.02 * f,
				sin(_time * 6.0 - i * 0.8) * 0.07 * f * _wave)
		seg.rotation.y = cos(_time * 6.0 - i * 0.8) * 0.35 * f * _wave


func _on_body_entered(body: Node3D) -> void:
	if _done or not body is PlayableCharacter or not (body as PlayableCharacter).player_controlled:
		return
	if not locked_hint.is_empty():
		if _hint_cooldown <= 0.0:
			_hint_cooldown = 4.0
			get_tree().call_group("hud", "show_hint", locked_hint, 4.0)
			Sfx.play("click", 0.6)
		return
	_done = true
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_parallel(true)
	tw.tween_property(_flag_root, "position:y", pole_height - 0.4, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_wave", 1.6, 1.2)
	_star.scale = Vector3.ONE * 1.8
	tw.tween_property(_star, "scale", Vector3.ONE * 1.2, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Fx.sparkle(self, _star.global_position, Palette.BULB, 30)
	Fx.ring_pop(self, global_position + Vector3.UP * 0.1, Palette.SIGNAL, 3.5)
	reached.emit(body)
