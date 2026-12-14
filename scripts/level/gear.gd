extends Area3D
## Spinning golden gear collectible.

signal collected(by: Node3D)

var _root: Node3D
var _time := 0.0
var _taken := false


func _enter_tree() -> void:
	add_to_group("gears")


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.55
	cs.shape = shape
	add_child(cs)

	_time = randf() * TAU
	_root = Node3D.new()
	add_child(_root)
	var gear := Node3D.new()
	gear.rotation.x = PI / 2
	_root.add_child(gear)

	var gold := Toon.make(Color(1.0, 0.8, 0.15), 0.25, 0.5)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.32
	ring.mesh = torus
	ring.material_override = gold
	gear.add_child(ring)
	for i in range(8):
		var ang := TAU * i / 8.0
		var tooth := MeshInstance3D.new()
		tooth.mesh = Toon.rounded_box(Vector3(0.14, 0.13, 0.14), 0.04, 2)
		tooth.material_override = gold
		tooth.position = Vector3(cos(ang) * 0.36, 0.0, sin(ang) * 0.36)
		tooth.rotation.y = -ang
		gear.add_child(tooth)
	var hub := MeshInstance3D.new()
	hub.mesh = Toon.cylinder(0.08, 0.08, 0.14)
	hub.material_override = Toon.make(Color(1.0, 0.55, 0.2), 0.2)
	gear.add_child(hub)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _taken:
		return
	_time += delta
	_root.rotation.y += 2.5 * delta
	_root.position.y = sin(_time * 2.5) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if _taken or not body is PlayableCharacter:
		return
	_taken = true
	collected.emit(body)
	Fx.sparkle(self, _root.global_position, Color(1.0, 0.85, 0.3), 20)
	Fx.ring_pop(self, _root.global_position, Color(1.0, 0.9, 0.5), 1.6)
	Sfx.play("gear", 1.0, 0.0, 0.02)
	set_deferred("monitoring", false)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_parallel(true)
	tw.tween_property(_root, "position:y", _root.position.y + 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_root, "rotation:y", _root.rotation.y + TAU * 2.0, 0.35)
	tw.tween_property(_root, "scale", Vector3.ONE * 1.6, 0.15)
	tw.chain().tween_property(_root, "scale", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
