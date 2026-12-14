extends Area3D
## Springy toy pad that launches whoever steps on it.

@export var bounce_strength := 20.0
@export var pad_color := Color(1.0, 0.45, 0.65)
@export var base_color := Color(0.6, 0.45, 1.0)

var _top: Node3D
var _spring: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.9
	shape.height = 0.6
	cs.shape = shape
	cs.position.y = 0.3
	add_child(cs)

	var base := MeshInstance3D.new()
	base.mesh = Toon.rounded_cylinder(1.05, 0.22, 0.08)
	base.material_override = Toon.make(base_color)
	base.position.y = 0.11
	add_child(base)

	_spring = Node3D.new()
	_spring.position.y = 0.22
	add_child(_spring)
	var coil_mat := Toon.make(Color(0.95, 0.95, 1.0), 0.05, 0.3, 0.9)
	for i in 2:
		var coil := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.45
		torus.outer_radius = 0.56
		coil.mesh = torus
		coil.material_override = coil_mat
		coil.position.y = 0.06 + i * 0.1
		_spring.add_child(coil)

	_top = Node3D.new()
	_top.position.y = 0.42
	add_child(_top)
	var pad := MeshInstance3D.new()
	pad.mesh = Toon.rounded_cylinder(0.85, 0.16, 0.07)
	pad.material_override = Toon.make(pad_color, 0.15, 0.3, 0.8)
	_top.add_child(pad)
	var star := MeshInstance3D.new()
	star.mesh = Toon.rounded_cylinder(0.32, 0.04, 0.02)
	star.material_override = Toon.make(Color(1, 1, 1), 0.3)
	star.position.y = 0.08
	_top.add_child(star)

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body is PlayableCharacter:
		return
	var character := body as PlayableCharacter
	if character.velocity.y > 0.5:
		return
	character.bounce(bounce_strength)
	Sfx.play("boing", character.voice_pitch)
	Fx.confetti(self, global_position + Vector3.UP * 0.5, 30)
	Fx.ring_pop(self, global_position + Vector3.UP * 0.3, Color(1.0, 0.7, 0.85), 2.6)

	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_top.scale = Vector3(1.25, 0.4, 1.25)
	_spring.scale = Vector3(1.1, 0.3, 1.1)
	tw.set_parallel(true)
	tw.tween_property(_top, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_spring, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
