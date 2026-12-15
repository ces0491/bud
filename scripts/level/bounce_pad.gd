extends Area3D
## A carnival drum that throws whoever lands on it into the air.

@export var bounce_strength := 20.0
@export var shell_color := Palette.RED
@export var head_color := Palette.CREAM

const RADIUS := 0.9
const CORDS := 12

var _top: Node3D
var _spring: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS
	shape.height = 0.6
	cs.shape = shape
	cs.position.y = 0.3
	add_child(cs)

	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	_add(self, _hoop(RADIUS + 0.04), brass, Vector3(0, 0.04, 0))

	# The shell squashes on a bounce; the head and top hoop spring back.
	_spring = Node3D.new()
	_spring.position.y = 0.04
	add_child(_spring)
	_add(_spring, Toon.cylinder(RADIUS, RADIUS, 0.38), Toon.make_surface(shell_color), Vector3(0, 0.19, 0))
	# Tension cords zigzag between the hoops.
	var cord := Toon.make_surface(head_color.darkened(0.15))
	var cord_mesh := Toon.cylinder(0.018, 0.018, 0.42)
	for i in CORDS:
		var a := TAU * i / CORDS
		var mi := _add(_spring, cord_mesh, cord, Vector3(cos(a), 0, sin(a)) * (RADIUS + 0.015) + Vector3(0, 0.19, 0))
		mi.basis = Basis(Vector3(-sin(a), 0, cos(a)), 0.5 if i % 2 == 0 else -0.5)

	_top = Node3D.new()
	_top.position.y = 0.42
	add_child(_top)
	_add(_top, Toon.rounded_cylinder(RADIUS - 0.03, 0.06, 0.02), Toon.make(head_color, 0.08, 0.2, 0.3), Vector3.ZERO)
	_add(_top, _hoop(RADIUS + 0.03), brass, Vector3.ZERO)
	var star := _add(_top, Toon.star(0.34, 0.15, 0.02), Toon.make(Palette.SIGNAL, 0.25, 0.2, 0.3), Vector3(0, 0.04, 0))
	star.rotation.x = -PI / 2

	body_entered.connect(_on_body_entered)


func _hoop(radius: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.05
	torus.outer_radius = radius + 0.04
	torus.rings = 36
	return torus


func _add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _on_body_entered(body: Node3D) -> void:
	if not body is PlayableCharacter:
		return
	var character := body as PlayableCharacter
	if character.velocity.y > 0.5:
		return
	character.bounce(bounce_strength)
	Sfx.play("boing", character.voice_pitch)
	Fx.confetti(self, global_position + Vector3.UP * 0.5, 30)
	Fx.ring_pop(self, global_position + Vector3.UP * 0.3, Palette.BULB, 2.6)

	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_top.scale = Vector3(1.2, 0.4, 1.2)
	_spring.scale = Vector3(1.08, 0.45, 1.08)
	tw.set_parallel(true)
	tw.tween_property(_top, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_spring, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
