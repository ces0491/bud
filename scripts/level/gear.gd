class_name Gear
extends Area3D
## Spinning brass gear, the levels' collectible, with a teal glow at its hub.
## A taken gear stays in the level, hidden, so a gear knocked loose by a hit
## and not grabbed back can return here (see restore()).

signal collected(by: Node3D)

## Hidden gears are invisible until Bud's scan finds them.
@export var hidden := false

var _root: Node3D
var _time := 0.0
var _taken := false
var _concealed := false
var _twinkle := 0.0


func _enter_tree() -> void:
	add_to_group("gears")
	if hidden and not _taken:
		add_to_group("hidden_gears")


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
	build_model(_root)

	body_entered.connect(_on_body_entered)
	if hidden:
		_concealed = true
		_root.visible = false
		monitoring = false


## The gear's look, standing on edge, added under `parent`. Loose gears use
## it too.
static func build_model(parent: Node3D) -> void:
	var gear := Node3D.new()
	gear.rotation.x = PI / 2
	parent.add_child(gear)
	# A little emission keeps the gears easy to spot on dark scenery.
	var gold := Toon.make(Color(0.95, 0.7, 0.3), 0.3, 0.45, 1.0)
	gold.set_shader_parameter("gloss", 70.0)
	gold.set_shader_parameter("rim_color", Toon.SCENERY_RIM)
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
	hub.material_override = Toon.make(Palette.GLOW_TEAL, 0.8, 0.3)
	gear.add_child(hub)


## Pops a hidden gear into view. Called by Bud's scan.
func reveal() -> void:
	if not _concealed:
		return
	_concealed = false
	remove_from_group("hidden_gears")
	_root.visible = true
	_root.scale = Vector3.ZERO
	set_deferred("monitoring", true)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(_root, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Fx.sparkle(self, global_position, Color(0.4, 0.95, 1.0), 24)
	Fx.ring_pop(self, global_position, Color(1.0, 0.9, 0.5), 2.0)
	Sfx.play("reveal", 1.0, 0.0, 0.0)


func is_concealed() -> bool:
	return _concealed


func is_taken() -> bool:
	return _taken


## Brings a taken gear back where it was found, to be picked up again.
func restore() -> void:
	if not _taken:
		return
	_taken = false
	_root.visible = true
	_root.position = Vector3.ZERO
	_root.scale = Vector3.ZERO
	set_deferred("monitoring", true)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(_root, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.sparkle(self, global_position, Color(1.0, 0.85, 0.3), 12)


func _physics_process(delta: float) -> void:
	if _taken:
		return
	_time += delta
	_root.rotation.y += 2.5 * delta
	_root.position.y = sin(_time * 2.5) * 0.12
	if _concealed:
		# A faint twinkle hints that something is hiding here.
		_twinkle -= delta
		if _twinkle <= 0.0:
			_twinkle = randf_range(2.5, 4.0)
			Fx.sparkle(self, global_position, Color(1, 1, 1), 3)


func _on_body_entered(body: Node3D) -> void:
	if _taken or _concealed or not body is PlayableCharacter:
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
	tw.chain().tween_callback(_root.hide)
