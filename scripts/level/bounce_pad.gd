extends Area3D
## Springy pad that launches whoever steps on it.

@export var bounce_strength := 20.0
@export var pad_color := Color(1.0, 0.45, 0.65)

var _top: Node3D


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
	base.mesh = Toon.cylinder(1.0, 1.05, 0.2)
	base.material_override = Toon.make(Color(0.6, 0.45, 1.0))
	base.position.y = 0.1
	add_child(base)

	_top = Node3D.new()
	_top.position.y = 0.2
	add_child(_top)
	var pad := MeshInstance3D.new()
	pad.mesh = Toon.cylinder(0.8, 0.85, 0.14)
	pad.material_override = Toon.make(pad_color, 0.25)
	pad.position.y = 0.07
	_top.add_child(pad)
	var dot := MeshInstance3D.new()
	dot.mesh = Toon.cylinder(0.3, 0.3, 0.02)
	dot.material_override = Toon.make(Color(1, 1, 1), 0.3)
	dot.position.y = 0.15
	_top.add_child(dot)

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body is PlayableCharacter:
		return
	var character := body as PlayableCharacter
	if character.velocity.y > 0.5:
		return
	character.bounce(bounce_strength)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_top.scale = Vector3(1.2, 0.3, 1.2)
	tw.tween_property(_top, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
