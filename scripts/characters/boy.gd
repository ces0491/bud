class_name Boy
extends PlayableCharacter
## The customisable hero. His whole look comes from `appearance`.

@export var appearance: BoyAppearance

var _body: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _walk_phase := 0.0
var _eyes: Array[Node3D] = []
var _blink_timer := 2.0
var _blink_left := 0.0


func apply_appearance(new_appearance: BoyAppearance) -> void:
	appearance = new_appearance
	rebuild_visual()


func _build_visual(root: Node3D) -> void:
	if appearance == null:
		appearance = BoyAppearance.new()
	var a := appearance
	var skin := Toon.make(a.skin_color)
	var hair := Toon.make(a.hair_color)
	var shirt := Toon.make(a.shirt_color)
	var pants := Toon.make(a.pants_color)
	var shoes := Toon.make(a.shoe_color)
	var accent := Toon.make(a.accent_color, 0.15)
	var white := Toon.make(Color(1, 1, 1), 0.1)
	var pupil := Toon.make(a.eye_color.darkened(0.35), 0.0, 0.0)
	var mouth := Toon.make(Color(0.55, 0.15, 0.2), 0.0, 0.0)
	var blush := Toon.make(Color(1.0, 0.58, 0.62), 0.0, 0.0)
	var sparkle := Toon.glow(Color.WHITE)

	_body = _pivot(root, Vector3.ZERO)

	# Legs and shoes.
	_leg_l = _pivot(_body, Vector3(0.13, 0.42, 0))
	_leg_r = _pivot(_body, Vector3(-0.13, 0.42, 0))
	for leg: Node3D in [_leg_l, _leg_r]:
		_part(leg, Toon.capsule(0.1, 0.36), pants, Vector3(0, -0.16, 0))
		_part(leg, Toon.sphere(0.12), shoes, Vector3(0, -0.36, 0.04), Vector3(1.0, 0.7, 1.4))

	# Torso, chest badge and a little backpack.
	_part(_body, Toon.capsule(0.27, 0.62), shirt, Vector3(0, 0.68, 0))
	_part(_body, Toon.cylinder(0.07, 0.07, 0.03), accent, Vector3(0, 0.78, 0.255), Vector3.ONE, Vector3(PI / 2, 0, 0))
	_part(_body, Toon.capsule(0.15, 0.38), accent, Vector3(0, 0.72, -0.3))

	# Arms.
	_arm_l = _pivot(_body, Vector3(0.28, 0.82, 0))
	_arm_r = _pivot(_body, Vector3(-0.28, 0.82, 0))
	for arm: Node3D in [_arm_l, _arm_r]:
		_part(arm, Toon.capsule(0.085, 0.38), shirt, Vector3(0, -0.15, 0))
		_part(arm, Toon.sphere(0.095), skin, Vector3(0, -0.36, 0))

	# Big friendly head.
	_head = _pivot(_body, Vector3(0, 1.2, 0))
	_part(_head, Toon.sphere(0.33), skin, Vector3.ZERO)
	_eyes.clear()
	for side in [-1.0, 1.0]:
		var x: float = side
		_part(_head, Toon.sphere(0.07), skin, Vector3(0.32 * x, -0.02, 0))
		var eye := _pivot(_head, Vector3(0.12 * x, 0.02, 0.29))
		_part(eye, Toon.sphere(0.075), white, Vector3.ZERO, Vector3(1.0, 1.25, 0.6))
		_part(eye, Toon.sphere(0.045), pupil, Vector3(0, 0, 0.04), Vector3(1.0, 1.2, 0.5))
		_part(eye, Toon.sphere(0.015), sparkle, Vector3(-0.015, 0.025, 0.065))
		_eyes.append(eye)
		_part(_head, Toon.sphere(0.05), blush, Vector3(0.2 * x, -0.1, 0.255), Vector3(1.0, 0.6, 0.4))
	_part(_head, Toon.capsule(0.025, 0.12), mouth, Vector3(0, -0.13, 0.305), Vector3.ONE, Vector3(0, 0, PI / 2))
	_build_hair(hair)


func _build_hair(hair: Material) -> void:
	match appearance.hair_style:
		BoyAppearance.HairStyle.MOP:
			_part(_head, Toon.sphere(0.35), hair, Vector3(0, 0.12, -0.04), Vector3(1.03, 0.75, 1.03))
			_part(_head, Toon.sphere(0.16), hair, Vector3(0.1, 0.24, 0.24), Vector3(1.4, 0.6, 0.8))
			_part(_head, Toon.sphere(0.13), hair, Vector3(-0.12, 0.22, 0.24), Vector3(1.2, 0.6, 0.8))
		BoyAppearance.HairStyle.SPIKY:
			_part(_head, Toon.sphere(0.34), hair, Vector3(0, 0.1, -0.03), Vector3(1.0, 0.72, 1.0))
			for i in range(8):
				var ang := TAU * i / 8.0
				var dir := Vector3(cos(ang) * 0.6, 1.0, sin(ang) * 0.6 - 0.2).normalized()
				var spike := _part(_head, Toon.cylinder(0.0, 0.1, 0.28), hair, Vector3(cos(ang) * 0.18, 0.28, sin(ang) * 0.18 - 0.04))
				spike.basis = Basis(Quaternion(Vector3.UP, dir))
			_part(_head, Toon.cylinder(0.0, 0.11, 0.3), hair, Vector3(0, 0.36, -0.02))
		BoyAppearance.HairStyle.BUZZ:
			_part(_head, Toon.sphere(0.338), hair, Vector3(0, 0.06, -0.01), Vector3(1.0, 0.8, 1.0))
		BoyAppearance.HairStyle.CURLY:
			_part(_head, Toon.sphere(0.34), hair, Vector3(0, 0.1, -0.03), Vector3(1.0, 0.72, 1.0))
			for i in range(10):
				var ang := TAU * i / 10.0
				var y := 0.16 + (i % 2) * 0.06
				_part(_head, Toon.sphere(0.12), hair, Vector3(cos(ang) * 0.27, y, sin(ang) * 0.27 - 0.04))
			_part(_head, Toon.sphere(0.14), hair, Vector3(0, 0.3, -0.02))


func _animate(delta: float, horizontal_speed: float) -> void:
	var k := 1.0 - exp(-15.0 * delta)
	var t := clampf(horizontal_speed / move_speed, 0.0, 1.0)
	var arm_out := 0.15
	var arm_swing := 0.0
	var leg_l := 0.0
	var leg_r := 0.0
	var bob := sin(anim_time * 2.5) * 0.012
	if is_on_floor():
		_walk_phase += delta * (6.0 + 8.0 * t)
		var s := sin(_walk_phase) * 0.9 * t
		leg_l = s
		leg_r = -s
		arm_swing = s * 0.9
		bob += absf(cos(_walk_phase)) * 0.07 * t
	else:
		leg_l = -0.6
		leg_r = 0.3
		arm_out = 2.3 if velocity.y > 0.0 else 1.1
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, leg_l, k)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, leg_r, k)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -arm_swing, k)
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, arm_swing, k)
	_arm_l.rotation.z = lerpf(_arm_l.rotation.z, arm_out, k)
	_arm_r.rotation.z = lerpf(_arm_r.rotation.z, -arm_out, k)
	_body.position.y = lerpf(_body.position.y, bob, k)
	_head.rotation.z = lerpf(_head.rotation.z, sin(_walk_phase) * 0.05 * t, k)

	# Blink every few seconds.
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(2.0, 4.5)
		_blink_left = 0.13
	_blink_left = maxf(_blink_left - delta, 0.0)
	var lid := 0.1 if _blink_left > 0.0 else 1.0
	for eye in _eyes:
		eye.scale.y = lerpf(eye.scale.y, lid, 1.0 - exp(-40.0 * delta))
