@tool
class_name Windup
extends Node3D
## One of the Barker's wind-up minions: an iron clockwork bruiser in his
## image (top hat, moustache) with glowing eyes, a chattering toothed jaw and
## a brass key turning in its back. It stomps to `patrol` (a local offset) and
## back, hunched forward with its claws up, snapping its jaw at each end, and
## knocks away the character you control if they touch (see
## PlayableCharacter.take_hit()).
## Raff's punch or slam scraps it for good. Bud's scan jams it for
## `jam_time` seconds, when it stands still and can't hurt anyone. The node's
## origin is the start of its beat, on the floor.

signal scrapped

@export var patrol := Vector3(5, 0, 0)
@export var speed := 2.0
@export var pause := 0.7
@export var jam_time := 3.5

## The body's dark iron, the eyes' glow, and how far it hunches forward.
const IRON := Color(0.27, 0.28, 0.34)
const EYE := Color(1.0, 0.32, 0.12)
const HUNCH := 0.24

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
var _torso: Node3D
var _jaw: Node3D
var _eye_mat: StandardMaterial3D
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
		# Stuck: rocking on the spot, jaw hanging, key still, the odd spark.
		_body.rotation.z = sin(_time * 18.0) * 0.08
		_jaw.rotation.x = 0.35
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
	# A clockwork stomp: legs stiff and quick, a rock side to side, claws
	# pumping, the jaw chattering. Stopped at the end of its beat, it snaps
	# its jaw slowly and the eyes flare with each bite.
	var step := _time * 9.0
	var swing := 0.5 if walking else 0.0
	_legs[0].rotation.x = sin(step) * swing
	_legs[1].rotation.x = -sin(step) * swing
	_arms[0].rotation.x = -1.15 - sin(step) * swing * 0.6
	_arms[1].rotation.x = -1.15 + sin(step) * swing * 0.6
	_hips.rotation.z = sin(step) * (0.07 if walking else 0.0)
	_hips.position.y = absf(sin(step)) * (0.05 if walking else 0.0)
	_torso.rotation.x = HUNCH + (absf(sin(step)) * 0.06 if walking else 0.0)
	var bite := absf(sin(_time * (13.0 if walking else 5.0)))
	_jaw.rotation.x = bite * (0.32 if walking else 0.5)
	_eye_mat.albedo_color = EYE.lerp(Color(1.0, 0.75, 0.45), 0.0 if walking else bite * 0.6)
	_key.rotation.z += delta * 4.0


func _show_jammed(jammed: bool) -> void:
	for e in _eyes:
		e.visible = not jammed
	for x in _crosses:
		x.visible = jammed


# --- Build ---------------------------------------------------------------------

func _build() -> void:
	var iron := Toon.make(IRON, 0.0, 0.3, 0.55)
	var dark := Toon.make(Palette.INK, 0.0, 0.2, 0.5)
	var red := Toon.make(Palette.RED, 0.0, 0.3, 0.6)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var tooth := Toon.make(Palette.CREAM, 0.0, 0.35, 0.6)
	var gullet := Toon.make(Color(0.32, 0.05, 0.07))
	_eye_mat = Toon.glow(EYE)

	_body = Node3D.new()
	add_child(_body)
	_hips = Node3D.new()
	_body.add_child(_hips)

	# Stubby iron legs in heavy boots.
	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.15 * side, 0.34, 0)
		_hips.add_child(leg)
		_part(leg, Toon.cylinder(0.07, 0.07, 0.26), iron, Vector3(0, -0.14, 0))
		_part(leg, Toon.rounded_box(Vector3(0.17, 0.11, 0.26), 0.04), dark, Vector3(0, -0.29, 0.04))
		_legs.append(leg)

	# Everything above the legs hunches forward, as if about to charge.
	_torso = Node3D.new()
	_torso.position.y = 0.36
	_torso.rotation.x = HUNCH
	_hips.add_child(_torso)

	# Iron drum body with a red band, brass rims and rivets.
	_part(_torso, Toon.rounded_cylinder(0.32, 0.48, 0.06), iron, Vector3(0, 0.26, 0))
	_part(_torso, Toon.cylinder(0.33, 0.33, 0.12), red, Vector3(0, 0.24, 0))
	for y: float in [0.04, 0.48]:
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.3
		torus.outer_radius = 0.36
		rim.mesh = torus
		rim.material_override = brass
		rim.position.y = y
		_torso.add_child(rim)
		_parts.append(rim)
	for k in 5:
		var a := (k - 2) * 0.45
		_part(_torso, Toon.sphere(0.025), brass, Vector3(sin(a) * 0.335, 0.24, cos(a) * 0.335))

	# Arms raised forward, ending in iron mitts with two prongs each.
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.38 * side, 0.4, 0.02)
		_torso.add_child(arm)
		_part(arm, Toon.cylinder(0.05, 0.05, 0.3), iron, Vector3(0, -0.15, 0))
		_part(arm, Toon.rounded_box(Vector3(0.15, 0.13, 0.15), 0.04), dark, Vector3(0, -0.33, 0))
		for prong: float in [-1.0, 1.0]:
			var claw := PrismMesh.new()
			claw.size = Vector3(0.05, 0.12, 0.05)
			var c := _part(arm, claw, brass, Vector3(0.04 * prong, -0.44, 0.0))
			c.rotation.z = PI
		_arms.append(arm)

	# Head: a tin box sat low on the body, with a jaw that chatters.
	var head := Node3D.new()
	head.position = Vector3(0, 0.66, 0.02)
	_torso.add_child(head)
	_part(head, Toon.rounded_box(Vector3(0.52, 0.28, 0.44), 0.06), iron, Vector3(0, 0.1, 0))
	# The inside of the mouth, seen when the jaw drops.
	_part(head, Toon.box(Vector3(0.42, 0.12, 0.34)), gullet, Vector3(0, -0.06, 0.02))
	for k in 5:
		var fang := PrismMesh.new()
		fang.size = Vector3(0.07, 0.09, 0.04)
		var f := _part(head, fang, tooth, Vector3((k - 2) * 0.08, -0.07, 0.19))
		f.rotation.z = PI
	# Angry eyes: glowing slits sloping down to the middle, under a heavy
	# iron brow.
	for side: float in [-1.0, 1.0]:
		var eye := _part(head, Toon.box(Vector3(0.13, 0.04, 0.02)), _eye_mat, Vector3(0.11 * side, 0.13, 0.222))
		eye.rotation.z = 0.32 * side
		_eyes.append(eye)
		var brow := _part(head, Toon.box(Vector3(0.17, 0.05, 0.07)), dark, Vector3(0.11 * side, 0.19, 0.21))
		brow.rotation.z = 0.45 * side
		var cross := Node3D.new()
		cross.position = Vector3(0.11 * side, 0.13, 0.228)
		cross.visible = false
		head.add_child(cross)
		for turn: float in [0.785, -0.785]:
			var bar := _part(cross, Toon.box(Vector3(0.11, 0.025, 0.02)), dark, Vector3.ZERO)
			bar.rotation.z = turn
		_crosses.append(cross)
		# The Barker's handlebar moustache, over the teeth.
		var tash := _part(head, Toon.capsule(0.032, 0.2), dark, Vector3(0.08 * side, 0.0, 0.23))
		tash.rotation.z = (PI / 2.0 - 0.3) * side
	# The jaw hinges at the back of the head.
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.04, -0.17)
	head.add_child(_jaw)
	_part(_jaw, Toon.rounded_box(Vector3(0.48, 0.11, 0.42), 0.04), iron, Vector3(0, -0.06, 0.18))
	for k in 4:
		var fang := PrismMesh.new()
		fang.size = Vector3(0.07, 0.08, 0.04)
		_part(_jaw, fang, tooth, Vector3((k - 1.5) * 0.09, 0.02, 0.33))
	# The Barker's top hat, cocked forward over the eyes.
	var hat := Node3D.new()
	hat.position = Vector3(0.07, 0.26, -0.02)
	hat.rotation = Vector3(0.2, 0, -0.22)
	head.add_child(hat)
	_part(hat, Toon.cylinder(0.25, 0.25, 0.03), dark, Vector3.ZERO)
	_part(hat, Toon.cylinder(0.14, 0.15, 0.26), dark, Vector3(0, 0.14, 0))
	_part(hat, Toon.cylinder(0.152, 0.152, 0.05), red, Vector3(0, 0.05, 0))

	# The key in its back, turning about the shaft.
	_key = Node3D.new()
	_key.position = Vector3(0, 0.28, -0.38)
	_torso.add_child(_key)
	var shaft := _part(_key, Toon.cylinder(0.035, 0.035, 0.2), brass, Vector3(0, 0, -0.02))
	shaft.rotation.x = PI / 2
	for side: float in [-1.0, 1.0]:
		var bow := MeshInstance3D.new()
		var torus2 := TorusMesh.new()
		torus2.inner_radius = 0.06
		torus2.outer_radius = 0.12
		bow.mesh = torus2
		bow.material_override = brass
		bow.rotation.x = PI / 2
		bow.position = Vector3(0.12 * side, 0, -0.13)
		_key.add_child(bow)
		_parts.append(bow)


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
