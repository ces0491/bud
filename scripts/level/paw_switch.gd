extends Area3D
## A paw plate: an iron floor switch with a neon paw that only Bud can press,
## and only while the player is controlling him. Pressing it calls
## activate() on every node in `targets`. Stays pressed once activated.

@export var targets: Array[NodePath] = []
@export var color := Palette.GLOW_TEAL

var _pressed := false
var _plate: Node3D
var _neon: StandardMaterial3D
var _hint_cooldown := 0.0
var _time := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.8
	shape.height = 0.8
	cs.shape = shape
	cs.position.y = 0.4
	add_child(cs)

	var iron := Toon.world_metal(Palette.IRON)
	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	_mesh(self, Toon.rounded_cylinder(0.98, 0.08, 0.02), brass, Vector3(0, 0.04, 0))
	for i in 8:
		var a := TAU * i / 8.0
		_mesh(self, Toon.sphere(0.045), iron, Vector3(cos(a) * 0.9, 0.085, sin(a) * 0.9))

	_plate = Node3D.new()
	_plate.position.y = 0.12
	add_child(_plate)
	_mesh(_plate, Toon.rounded_cylinder(0.82, 0.1, 0.03), iron, Vector3.ZERO)
	_neon = Toon.glow(color.darkened(0.35))
	_mesh(_plate, Toon.sphere(0.2), _neon, Vector3(0, 0.05, -0.06), Vector3(1.0, 0.18, 0.85))
	for toe: Vector3 in [Vector3(-0.21, 0.05, 0.14), Vector3(-0.08, 0.05, 0.25), Vector3(0.08, 0.05, 0.25), Vector3(0.21, 0.05, 0.14)]:
		_mesh(_plate, Toon.sphere(0.075), _neon, toe, Vector3(1.0, 0.22, 1.0))
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.6
	torus.outer_radius = 0.66
	ring.mesh = torus
	ring.material_override = _neon
	ring.position.y = 0.05
	ring.scale.y = 0.3
	_plate.add_child(ring)


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)


func _physics_process(delta: float) -> void:
	_time += delta
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	if _pressed:
		return
	# A slow neon flicker so it reads as waiting.
	var f := 0.55 + 0.25 * sin(_time * 3.0) + (0.2 if fmod(_time, 2.7) < 0.06 else 0.0)
	_neon.albedo_color = color.darkened(1.0 - f)
	# Poll overlaps so swapping to Bud while standing on the plate also works.
	for body in get_overlapping_bodies():
		if body is PlayableCharacter:
			_try_press(body as PlayableCharacter)


func _try_press(c: PlayableCharacter) -> void:
	if _pressed or not c.player_controlled:
		return
	if not c is Bud:
		if _hint_cooldown <= 0.0:
			_hint_cooldown = 4.0
			get_tree().call_group("hud", "show_hint", "That plate only answers to Bud's paw. Swap to Bud.", 3.5)
			Sfx.play("click", 0.6)
		return
	_pressed = true
	_neon.albedo_color = color
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(_plate, "position:y", 0.06, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("switch", 1.0, 0.0, 0.0)
	Fx.sparkle(self, global_position + Vector3.UP * 0.4, color, 20)
	Fx.ring_pop(self, global_position + Vector3.UP * 0.1, color, 3.0)
	(c as Bud).emote_happy(1.5)
	Sfx.play("bark", 1.0, 0.0, 0.08)
	for path in targets:
		var n := get_node_or_null(path)
		if n and n.has_method("activate"):
			n.activate()
