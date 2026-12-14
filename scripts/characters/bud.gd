class_name Bud
extends PlayableCharacter
## Bud the robot dog: small, quick, fits through tiny gaps and can hover
## by holding Jump in the air.

@export var shell_color := Color(0.96, 0.97, 1.0)
@export var accent_color := Color(1.0, 0.6, 0.2)
@export var eye_color := Color(0.3, 0.95, 1.0)

var _body: Node3D
var _head: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _jet: MeshInstance3D
var _trail: CPUParticles3D
var _eyes: Array[Node3D] = []
var _trot := 0.0
var _blink_timer := 1.5
var _blink_left := 0.0


func _build_visual(root: Node3D) -> void:
	var shell := Toon.make(shell_color, 0.05, 0.4)
	var accent := Toon.make(accent_color, 0.1)
	var joint := Toon.make(Color(0.7, 0.75, 0.88))
	var visor := Toon.make(Color(0.08, 0.1, 0.22), 0.0, 0.2)
	var eyes := Toon.glow(eye_color)
	var bulb := Toon.glow(accent_color)

	_body = _pivot(root, Vector3.ZERO)
	_part(_body, Toon.capsule(0.22, 0.66), shell, Vector3(0, 0.4, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
	_part(_body, Toon.cylinder(0.228, 0.228, 0.12), accent, Vector3(0, 0.4, -0.04), Vector3.ONE, Vector3(PI / 2, 0, 0))

	# Legs: front-left, front-right, back-left, back-right.
	_legs.clear()
	for pos in [Vector3(0.13, 0.3, 0.2), Vector3(-0.13, 0.3, 0.2), Vector3(0.13, 0.3, -0.2), Vector3(-0.13, 0.3, -0.2)]:
		var leg := _pivot(_body, pos)
		_part(leg, Toon.capsule(0.065, 0.26), joint, Vector3(0, -0.12, 0))
		_part(leg, Toon.sphere(0.08), accent, Vector3(0, -0.26, 0.02), Vector3(1.0, 0.6, 1.2))
		_legs.append(leg)

	# Head with a screen face.
	_head = _pivot(_body, Vector3(0, 0.62, 0.3))
	_part(_head, Toon.sphere(0.24), shell, Vector3.ZERO)
	_part(_head, Toon.sphere(0.19), visor, Vector3(0, 0, 0.15), Vector3(1.0, 0.75, 0.5))
	_eyes.clear()
	for side in [-1.0, 1.0]:
		var x: float = side
		var eye := _pivot(_head, Vector3(0.075 * x, 0.02, 0.24))
		_part(eye, Toon.sphere(0.045), eyes, Vector3.ZERO, Vector3(1.0, 1.3, 0.5))
		_eyes.append(eye)
	_ear_l = _pivot(_head, Vector3(0.2, 0.1, 0))
	_ear_r = _pivot(_head, Vector3(-0.2, 0.1, 0))
	for ear: Node3D in [_ear_l, _ear_r]:
		_part(ear, Toon.capsule(0.06, 0.26), accent, Vector3(0, -0.1, 0), Vector3(1.0, 1.0, 0.6))
	_part(_head, Toon.cylinder(0.012, 0.012, 0.18), joint, Vector3(0, 0.3, -0.02))
	_part(_head, Toon.sphere(0.04), bulb, Vector3(0, 0.4, -0.02))

	# Waggy tail.
	_tail = _pivot(_body, Vector3(0, 0.5, -0.3))
	_tail.rotation.x = -0.6
	_part(_tail, Toon.capsule(0.04, 0.22), joint, Vector3(0, 0.1, 0))
	_part(_tail, Toon.sphere(0.06), bulb, Vector3(0, 0.22, 0))

	# Hover jet (only visible while hovering).
	_jet = _part(_body, Toon.cylinder(0.12, 0.0, 0.35), Toon.glow(eye_color, 0.8), Vector3.ZERO)
	_jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jet.visible = false

	# Sparkly jet trail while hovering.
	_trail = CPUParticles3D.new()
	_trail.emitting = false
	_trail.amount = 28
	_trail.lifetime = 0.4
	_trail.local_coords = false
	var dot := SphereMesh.new()
	dot.radius = 0.05
	dot.height = 0.1
	dot.radial_segments = 8
	dot.rings = 4
	_trail.mesh = dot
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail.material_override = trail_mat
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(eye_color, 1.0), Color(1, 1, 1, 0)])
	_trail.color_ramp = fade
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	_trail.scale_amount_curve = shrink
	_trail.direction = Vector3.DOWN
	_trail.spread = 15.0
	_trail.initial_velocity_min = 1.5
	_trail.initial_velocity_max = 2.5
	_trail.gravity = Vector3.ZERO
	_body.add_child(_trail)
	_trail.position = Vector3(0, 0.1, 0)


func _animate(delta: float, horizontal_speed: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	var t := clampf(horizontal_speed / move_speed, 0.0, 1.0)
	if is_on_floor():
		_trot += delta * (5.0 + 12.0 * t)
		var s := sin(_trot) * 0.9 * t
		_legs[0].rotation.x = lerpf(_legs[0].rotation.x, s, k)
		_legs[3].rotation.x = lerpf(_legs[3].rotation.x, s, k)
		_legs[1].rotation.x = lerpf(_legs[1].rotation.x, -s, k)
		_legs[2].rotation.x = lerpf(_legs[2].rotation.x, -s, k)
		_body.position.y = lerpf(_body.position.y, absf(sin(_trot)) * 0.04 * t, k)
	else:
		for i in _legs.size():
			var target := -0.6 if i < 2 else 0.6
			if is_hovering:
				target *= 0.3
			_legs[i].rotation.x = lerpf(_legs[i].rotation.x, target, k)
		_body.position.y = lerpf(_body.position.y, 0.0, k)

	var ear := 0.35 + sin(anim_time * 3.0) * 0.05
	if not is_on_floor():
		ear = 1.3 + sin(anim_time * 30.0) * 0.2 if is_hovering else 1.2
	_ear_l.rotation.z = lerpf(_ear_l.rotation.z, ear, k)
	_ear_r.rotation.z = lerpf(_ear_r.rotation.z, -ear, k)

	var wag_speed := 18.0 if t < 0.2 else 10.0
	_tail.rotation.y = sin(anim_time * wag_speed) * 0.7

	var look := -0.15 if velocity.y > 2.0 else sin(anim_time * 2.0) * 0.05
	_head.rotation.x = lerpf(_head.rotation.x, look, k)

	_jet.visible = is_hovering
	_trail.emitting = is_hovering
	if is_hovering:
		_jet.scale = Vector3(1.0, 0.8 + randf() * 0.4, 1.0)

	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(1.8, 4.0)
		_blink_left = 0.12
	_blink_left = maxf(_blink_left - delta, 0.0)
	var lid := 0.15 if _blink_left > 0.0 else 1.0
	for eye in _eyes:
		eye.scale.y = lerpf(eye.scale.y, lid, 1.0 - exp(-40.0 * delta))
