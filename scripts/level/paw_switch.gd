extends Area3D
## A glowing paw switch. Only the right character (Bud by default) can press
## it, and only while the player is controlling them. Pressing it calls
## activate() on every node in `targets`. Stays pressed once activated.

enum Who { BUD, BOY, ANYONE }
enum Icon { PAW, STAR }

@export var who: Who = Who.BUD
@export var icon: Icon = Icon.PAW
@export var targets: Array[NodePath] = []
@export var color := Color(0.3, 0.95, 1.0)

var _pressed := false
var _button: Node3D
var _glow: ShaderMaterial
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

	_mesh(self, Toon.rounded_cylinder(0.95, 0.06, 0.02), Toon.make(color.darkened(0.2)), Vector3(0, 0.03, 0))
	_mesh(self, Toon.rounded_cylinder(0.88, 0.16, 0.06), Toon.make(Color(0.96, 0.96, 1.0), 0.05, 0.3, 0.8), Vector3(0, 0.1, 0))

	_button = Node3D.new()
	_button.position.y = 0.22
	add_child(_button)
	_glow = Toon.make(color, 0.3, 0.3, 0.8)
	_mesh(_button, Toon.rounded_cylinder(0.7, 0.14, 0.06), _glow, Vector3.ZERO)
	var paw := Toon.make(Color(1, 1, 1), 0.2, 0.2, 0.6)
	if icon == Icon.STAR:
		var star := MeshInstance3D.new()
		star.mesh = Toon.star(0.34, 0.15, 0.06)
		star.material_override = paw
		star.position.y = 0.08
		star.rotation.x = -PI / 2
		_button.add_child(star)
		return
	_mesh(_button, Toon.sphere(0.2), paw, Vector3(0, 0.07, -0.06), Vector3(1.0, 0.25, 0.85))
	for toe: Vector3 in [Vector3(-0.21, 0.07, 0.14), Vector3(-0.08, 0.07, 0.25), Vector3(0.08, 0.07, 0.25), Vector3(0.21, 0.07, 0.14)]:
		_mesh(_button, Toon.sphere(0.075), paw, toe, Vector3(1.0, 0.3, 1.0))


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
	_button.position.y = 0.22 + sin(_time * 3.0) * 0.02
	_glow.set_shader_parameter("emission_strength", 0.25 + 0.2 * sin(_time * 4.0))
	# Poll overlaps so swapping to Bud while standing on the pad also works.
	for body in get_overlapping_bodies():
		if body is PlayableCharacter:
			_try_press(body as PlayableCharacter)


func _accepts(c: PlayableCharacter) -> bool:
	match who:
		Who.BUD:
			return c is Bud
		Who.BOY:
			return c is Boy
	return true


func _try_press(c: PlayableCharacter) -> void:
	if _pressed or not c.player_controlled:
		return
	if not _accepts(c):
		if _hint_cooldown <= 0.0:
			_hint_cooldown = 4.0
			var text := "Only Bud's paw can press this switch! Swap to Bud." if who == Who.BUD else "Only the Boy is heavy enough for this switch!"
			get_tree().call_group("hud", "show_hint", text, 3.5)
			Sfx.play("click", 0.6)
		return
	_pressed = true
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_parallel(true)
	tw.tween_property(_button, "position:y", 0.1, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: _glow.set_shader_parameter("emission_strength", v), 0.3, 1.0, 0.3)
	Sfx.play("switch", 1.0, 0.0, 0.0)
	Fx.sparkle(self, global_position + Vector3.UP * 0.4, color, 20)
	Fx.ring_pop(self, global_position + Vector3.UP * 0.1, color, 3.0)
	if c is Bud:
		(c as Bud).emote_happy(1.5)
		Sfx.play("bark", 1.0, 0.0, 0.08)
	for path in targets:
		var n := get_node_or_null(path)
		if n and n.has_method("activate"):
			n.activate()
