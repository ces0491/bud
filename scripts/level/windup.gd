@tool
class_name Windup
extends Node3D
## One of the Barker's wind-up minions: a tin toy in his image (drum body,
## top hat, moustache) with a brass key turning in its back. It marches to
## `patrol` (a local offset) and back, pausing at each end, and knocks away
## the character you control if they touch (see PlayableCharacter.take_hit()).
## Raff's punch or slam scraps it for good. Bud's scan jams it for
## `jam_time` seconds, when it stands still and can't hurt anyone. The node's
## origin is the start of its beat, on the floor.

signal scrapped

@export var patrol := Vector3(5, 0, 0)
@export var speed := 2.0
@export var pause := 0.7
@export var jam_time := 3.5

## For Raff's punch and slam (see the "punchable" group in raff.gd).
var punch_radius := 1.1
var is_scrapped := false
var jammed_left := 0.0

var _start := Vector3.ZERO
var _offset := Vector3.ZERO
var _along := 0.0
var _dir := 1.0
var _wait := 0.0
var _time := 0.0
var _yaw := 0.0
var _spark_timer := 0.0

var _body: Node3D
var _hips: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _key: Node3D
var _eyes: Array[Node3D] = []
var _crosses: Array[Node3D] = []
var _area: Area3D
var _parts: Array[MeshInstance3D] = []


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	add_to_group("punchable")
	add_to_group("jammable")
	_start = position
	_offset = transform.basis * patrol
	_yaw = atan2(_offset.x, _offset.z)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.3
	cs.shape = shape
	cs.position.y = 0.65
	_area.add_child(cs)
	add_child(_area)


func punch_target() -> Vector3:
	return global_position + Vector3.UP * 0.6


func punched(by: Node3D) -> void:
	scrap(by)


## Jams the works for a while. Called by Bud's scan.
func jam(_by: Node3D) -> void:
	if is_scrapped:
		return
	if jammed_left <= 0.0:
		Sfx.play_at("unplug", global_position)
	jammed_left = jam_time
	Fx.sparkle(self, global_position + Vector3.UP * 0.9, Color(0.4, 0.95, 1.0), 16)


func is_jammed() -> bool:
	return jammed_left > 0.0


## Knocks it to bits that scatter away from `by`.
func scrap(by: Node3D) -> void:
	if is_scrapped:
		return
	is_scrapped = true
	remove_from_group("punchable")
	remove_from_group("jammable")
	var away := global_position - by.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	_burst(away)
	Fx.dust(self, global_position + Vector3.UP * 0.5, 12, true)
	Fx.sparkle(self, global_position + Vector3.UP * 0.7, Palette.BRASS, 16)
	Sfx.play_at("clank", global_position)
	Sfx.play_at("smash", global_position, 22.0, 1.3)
	scrapped.emit()
	queue_free()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or is_scrapped:
		return
	_time += delta
	if jammed_left > 0.0:
		jammed_left -= delta
		# Stuck: rocking on the spot, key still, the odd spark.
		_body.rotation.z = sin(_time * 18.0) * 0.08
		_spark_timer -= delta
		if _spark_timer <= 0.0:
			_spark_timer = 0.4
			Fx.sparkle(self, _key.global_position, Color(1.0, 0.85, 0.4), 4)
		_show_jammed(true)
		return
	_show_jammed(false)
	_march(delta)
	for body in _area.get_overlapping_bodies():
		if body is PlayableCharacter:
			(body as PlayableCharacter).take_hit(global_position)


func _march(delta: float) -> void:
	var length := _offset.length()
	var walking := false
	if length < 0.01:
		pass
	elif _wait > 0.0:
		_wait -= delta
		var want := atan2(_offset.x * _dir, _offset.z * _dir)
		_yaw = lerp_angle(_yaw, want, 1.0 - exp(-8.0 * delta))
	else:
		walking = true
		_along += _dir * speed * delta / length
		if _along >= 1.0 or _along <= 0.0:
			_along = clampf(_along, 0.0, 1.0)
			_dir = -_dir
			_wait = pause
		position = _start + _offset * _along
	_body.rotation.y = _yaw
	_body.rotation.z = 0.0
	# A clockwork waddle: legs stiff and quick, a rock side to side.
	var step := _time * 9.0
	var swing := 0.5 if walking else 0.0
	_legs[0].rotation.x = sin(step) * swing
	_legs[1].rotation.x = -sin(step) * swing
	_arms[0].rotation.x = -sin(step) * swing * 0.8
	_arms[1].rotation.x = sin(step) * swing * 0.8
	_hips.rotation.z = sin(step) * (0.06 if walking else 0.0)
	_hips.position.y = absf(sin(step)) * (0.04 if walking else 0.0)
	_key.rotation.z += delta * 4.0


func _show_jammed(jammed: bool) -> void:
	for e in _eyes:
		e.visible = not jammed
	for x in _crosses:
		x.visible = jammed


# --- Build ---------------------------------------------------------------------

func _build() -> void:
	var tin := Toon.make(Palette.CREAM, 0.0, 0.35, 0.7)
	var red := Toon.make(Palette.RED, 0.0, 0.3, 0.6)
	var black := Toon.make(Palette.INK, 0.0, 0.2, 0.5)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var cheek := Toon.make(Color(0.95, 0.5, 0.5))

	_body = Node3D.new()
	add_child(_body)
	_hips = Node3D.new()
	_body.add_child(_hips)

	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.13 * side, 0.36, 0)
		_hips.add_child(leg)
		_part(leg, Toon.cylinder(0.06, 0.06, 0.3), tin, Vector3(0, -0.16, 0))
		_part(leg, Toon.rounded_box(Vector3(0.13, 0.08, 0.2), 0.03), red, Vector3(0, -0.32, 0.03))
		_legs.append(leg)

	# Drum body, with brass rims and a cream band.
	_part(_hips, Toon.rounded_cylinder(0.3, 0.46, 0.05), red, Vector3(0, 0.6, 0))
	_part(_hips, Toon.cylinder(0.31, 0.31, 0.1), tin, Vector3(0, 0.6, 0))
	for y: float in [0.38, 0.82]:
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.28
		torus.outer_radius = 0.34
		rim.mesh = torus
		rim.material_override = brass
		rim.position.y = y
		_hips.add_child(rim)
		_parts.append(rim)

	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.34 * side, 0.74, 0)
		_hips.add_child(arm)
		_part(arm, Toon.cylinder(0.045, 0.045, 0.32), tin, Vector3(0, -0.15, 0))
		_part(arm, Toon.sphere(0.075), Toon.make(Palette.CREAM), Vector3(0, -0.33, 0))
		_arms.append(arm)

	# Head: a tin ball with painted eyes, cheeks and the Barker's moustache.
	var head := Node3D.new()
	head.position = Vector3(0, 1.08, 0)
	_hips.add_child(head)
	_part(head, Toon.sphere(0.24), tin, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var eye := _part(head, Toon.sphere(0.04), black, Vector3(0.085 * side, 0.04, 0.205))
		eye.scale = Vector3(1.0, 1.4, 0.6)
		_eyes.append(eye)
		var cross := Node3D.new()
		cross.position = Vector3(0.085 * side, 0.04, 0.215)
		cross.visible = false
		head.add_child(cross)
		for turn: float in [0.785, -0.785]:
			var bar := _part(cross, Toon.box(Vector3(0.11, 0.025, 0.02)), black, Vector3.ZERO)
			bar.rotation.z = turn
		_crosses.append(cross)
		var c := _part(head, Toon.sphere(0.04), cheek, Vector3(0.15 * side, -0.05, 0.17))
		c.scale = Vector3(1.0, 0.6, 0.4)
		var tash := _part(head, Toon.capsule(0.03, 0.16), black, Vector3(0.06 * side, -0.07, 0.215))
		tash.rotation.z = (PI / 2.0 - 0.35) * side
	# Top hat with a red band.
	_part(head, Toon.cylinder(0.3, 0.3, 0.03), black, Vector3(0, 0.2, 0))
	_part(head, Toon.cylinder(0.17, 0.18, 0.3), black, Vector3(0, 0.36, 0))
	_part(head, Toon.cylinder(0.182, 0.182, 0.06), red, Vector3(0, 0.26, 0))

	# The key in its back, turning about the shaft.
	_key = Node3D.new()
	_key.position = Vector3(0, 0.62, -0.36)
	_hips.add_child(_key)
	var shaft := _part(_key, Toon.cylinder(0.03, 0.03, 0.18), brass, Vector3(0, 0, -0.02))
	shaft.rotation.x = PI / 2
	for side: float in [-1.0, 1.0]:
		var bow := MeshInstance3D.new()
		var torus2 := TorusMesh.new()
		torus2.inner_radius = 0.05
		torus2.outer_radius = 0.1
		bow.mesh = torus2
		bow.material_override = brass
		bow.rotation.x = PI / 2
		bow.position = Vector3(0.1 * side, 0, -0.12)
		_key.add_child(bow)
		_parts.append(bow)
	_key.rotation.y = 0.0


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	_parts.append(m)
	return m


## Its pieces fly out away from the blow, tumble, land and shrink away.
func _burst(away: Vector3) -> void:
	var root := get_tree().current_scene if get_tree().current_scene else get_tree().root
	var picked := 0
	for src in _parts:
		if picked >= 10 or not is_instance_valid(src):
			break
		if randf() > 0.6:
			continue
		picked += 1
		var bit := MeshInstance3D.new()
		bit.mesh = src.mesh
		bit.material_override = src.material_override
		root.add_child(bit)
		bit.global_transform = src.global_transform
		var dir := (away + Vector3(randf_range(-0.9, 0.9), randf_range(0.6, 1.4), randf_range(-0.9, 0.9))).normalized()
		var dist := randf_range(1.0, 2.4)
		var land := bit.global_position + dir * dist
		land.y = global_position.y + 0.05
		var peak := bit.global_position + dir * dist * 0.5 + Vector3.UP * randf_range(0.6, 1.3)
		var tw := bit.create_tween()
		tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.set_parallel(true)
		tw.tween_property(bit, "global_position", peak, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(bit, "rotation", bit.rotation + Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)), 0.5)
		tw.chain().tween_property(bit, "global_position", land, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_interval(randf_range(0.8, 1.4))
		tw.chain().tween_property(bit, "scale", Vector3.ZERO, 0.3)
		tw.chain().tween_callback(bit.queue_free)
