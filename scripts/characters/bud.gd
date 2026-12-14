class_name Bud
extends PlayableCharacter
## Bud the robot dog: small, quick, fits through tiny gaps and can hover
## by holding Jump in the air. Built like a glossy collectible toy:
## panelled shell over a dark core, chrome joints and a screen face.

@export var shell_color := Color(0.97, 0.97, 1.0)
@export var accent_color := Color(1.0, 0.6, 0.2)
@export var eye_color := Color(0.3, 0.95, 1.0)

const CORE_COLOR := Color(0.2, 0.22, 0.3)
const CHROME_COLOR := Color(0.78, 0.82, 0.92)
const VISOR_COLOR := Color(0.05, 0.07, 0.16)

var _body: Node3D
var _head: Node3D
var _head_look: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _jets: Array[MeshInstance3D] = []
var _trail: CPUParticles3D
var _eyes: Array[Node3D] = []
var _eyes_open: Array[Node3D] = []
var _eyes_happy: Array[Node3D] = []
var _trot := 0.0
var _blink_timer := 1.5
var _blink_left := 0.0
var _happy_left := 0.0
var _idle_time := 0.0
var _look_timer := 1.0
var _look_target := Vector2.ZERO  # x = yaw, y = tilt
var _ear_twitch := 0.0
var _sniff_left := 0.0
var _sniff_cooldown := 0.0
var _auto_sniff_timer := 0.0

const SNIFF_RADIUS := 8.0
const AUTO_SNIFF_RADIUS := 3.5


func _physics_process(delta: float) -> void:
	super(delta)
	_sniff_cooldown = maxf(_sniff_cooldown - delta, 0.0)
	if frozen:
		return
	if player_controlled:
		if Input.is_action_just_pressed("ability"):
			sniff()
	else:
		# Following along, Bud's nose finds hidden gears all by itself.
		_auto_sniff_timer -= delta
		if _auto_sniff_timer <= 0.0:
			_auto_sniff_timer = 0.4
			for gear: Node3D in get_tree().get_nodes_in_group("hidden_gears"):
				if global_position.distance_to(gear.global_position) <= AUTO_SNIFF_RADIUS:
					_sniff_left = 0.7
					gear.call("reveal")
					emote_happy(1.5)
					Sfx.play("bark", 1.0, 0.0, 0.08)
					get_tree().call_group("hud", "show_hint", "Bud sniffed out a hidden gear!", 2.5)


## Big sniff wave: reveals hidden gears nearby, or shows a sparkly trail
## pointing toward the closest one.
func sniff() -> void:
	if _sniff_cooldown > 0.0:
		return
	_sniff_cooldown = 1.0
	_sniff_left = 0.8
	Sfx.play("sniff", 1.0)
	Fx.ring_pop(self, global_position + Vector3.UP * 0.1, eye_color, SNIFF_RADIUS * 2.0)
	var found := false
	var nearest: Node3D = null
	var nearest_dist := INF
	for gear: Node3D in get_tree().get_nodes_in_group("hidden_gears"):
		var d := global_position.distance_to(gear.global_position)
		if d <= SNIFF_RADIUS:
			gear.call("reveal")
			found = true
		elif d < nearest_dist:
			nearest_dist = d
			nearest = gear
	if found:
		emote_happy(1.5)
		Sfx.play("bark", 1.0, 0.0, 0.08)
	elif nearest != null and nearest_dist < 35.0:
		_sparkle_trail(nearest.global_position)
		get_tree().call_group("hud", "show_hint", "Bud smells something that way! Follow the sparkles.", 2.5)
	else:
		get_tree().call_group("hud", "show_hint", "Bud can't smell any hidden gears around here.", 2.5)


func _sparkle_trail(target: Vector3) -> void:
	var start := global_position + Vector3.UP * 0.4
	var dir := target - start
	var steps := mini(int(dir.length() / 1.5), 10)
	for i in range(1, steps + 1):
		var p := start + dir.normalized() * 1.5 * i
		get_tree().create_timer(0.08 * i).timeout.connect(func() -> void: Fx.sparkle(self, p, eye_color, 5))


## Bud's screen shows happy ^ ^ eyes for a moment.
func emote_happy(duration: float = 1.2) -> void:
	_happy_left = maxf(_happy_left, duration)


func celebrate() -> void:
	super()
	emote_happy(1.4)


func bounce(strength: float) -> void:
	super(strength)
	emote_happy(1.0)


# --- Build ---------------------------------------------------------------------

func _build_visual(root: Node3D) -> void:
	var shell := _glossy(shell_color, 0.05, 0.35, 0.9, 60.0)
	var accent := _glossy(accent_color, 0.08, 0.3, 0.8, 50.0)
	var core := Toon.make(CORE_COLOR, 0.0, 0.1, 0.3)
	var chrome := _glossy(CHROME_COLOR, 0.0, 0.6, 1.2, 90.0)
	var visor := _glossy(VISOR_COLOR, 0.0, 0.35, 1.4, 120.0)
	var gold := _glossy(Color(1.0, 0.82, 0.3), 0.1, 0.4, 1.2, 80.0)
	var screw := Toon.make(Color(0.55, 0.58, 0.68), 0.0, 0.2, 0.8)
	var eyes := Toon.glow(eye_color)
	var bulb := Toon.glow(accent_color)

	_body = _pivot(root, Vector3.ZERO)

	# Torso: dark core peeking through seams between shell panels.
	_part(_body, Toon.rounded_box(Vector3(0.34, 0.3, 0.6), 0.12), core, Vector3(0, 0.43, 0))
	_part(_body, Toon.rounded_box(Vector3(0.38, 0.34, 0.22), 0.13), shell, Vector3(0, 0.44, 0.2))
	_part(_body, Toon.rounded_box(Vector3(0.365, 0.325, 0.12), 0.1), accent, Vector3(0, 0.44, 0.02))
	_part(_body, Toon.rounded_box(Vector3(0.38, 0.34, 0.24), 0.13), shell, Vector3(0, 0.44, -0.17))
	_jets.clear()
	for side: float in [-1.0, 1.0]:
		# Side badge and panel screws.
		_part(_body, Toon.rounded_cylinder(0.055, 0.02, 0.008, 20, 2), accent, Vector3(0.19 * side, 0.45, 0.2), Vector3.ONE, Vector3(0, 0, PI / 2))
		for z: float in [0.28, 0.12, -0.08, -0.26]:
			_part(_body, Toon.sphere(0.012), screw, Vector3(0.188 * side, 0.55, z))
		# Thruster pods with glowing exhaust rings.
		_part(_body, Toon.capsule(0.065, 0.24), chrome, Vector3(0.22 * side, 0.5, -0.13), Vector3.ONE, Vector3(PI / 2, 0, 0))
		_part(_body, Toon.rounded_cylinder(0.05, 0.02, 0.008, 16, 2), bulb, Vector3(0.22 * side, 0.5, -0.255), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var jet := _part(_body, Toon.cylinder(0.06, 0.0, 0.26), Toon.glow(eye_color, 0.8), Vector3(0.22 * side, 0.31, -0.13))
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jet.visible = false
		_jets.append(jet)

	# Collar with a gold name tag.
	var collar := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.11
	ring.outer_radius = 0.15
	collar.mesh = ring
	collar.material_override = accent
	collar.position = Vector3(0, 0.58, 0.27)
	collar.rotation.x = 0.5
	_body.add_child(collar)
	_part(_body, Toon.rounded_cylinder(0.04, 0.015, 0.006, 16, 2), gold, Vector3(0, 0.49, 0.37), Vector3.ONE, Vector3(PI / 2 - 0.3, 0, 0))

	# Legs: front-left, front-right, back-left, back-right. Segmented with chrome joints.
	_legs.clear()
	for pos: Vector3 in [Vector3(0.15, 0.3, 0.2), Vector3(-0.15, 0.3, 0.2), Vector3(0.15, 0.3, -0.2), Vector3(-0.15, 0.3, -0.2)]:
		var leg := _pivot(_body, pos)
		_part(leg, Toon.sphere(0.06), chrome, Vector3.ZERO)
		_part(leg, Toon.rounded_box(Vector3(0.1, 0.15, 0.1), 0.045), shell, Vector3(0, -0.08, 0))
		_part(leg, Toon.capsule(0.038, 0.12), core, Vector3(0, -0.18, 0))
		_part(leg, Toon.rounded_box(Vector3(0.12, 0.07, 0.15), 0.033), accent, Vector3(0, -0.255, 0.02))
		_legs.append(leg)

	# Head: rounded helmet with a glossy screen face and a muzzle.
	_head = _pivot(_body, Vector3(0, 0.62, 0.3))
	_head_look = _pivot(_head, Vector3.ZERO)
	_part(_head_look, Toon.sphere(0.075), chrome, Vector3(0, -0.07, -0.05))
	_part(_head_look, Toon.rounded_box(Vector3(0.42, 0.34, 0.36), 0.15), shell, Vector3(0, 0.04, 0.02))
	_part(_head_look, Toon.rounded_box(Vector3(0.43, 0.06, 0.3), 0.03), accent, Vector3(0, 0.2, -0.02))
	_part(_head_look, Toon.rounded_box(Vector3(0.34, 0.21, 0.06), 0.05), visor, Vector3(0, 0.06, 0.185))
	var glare := _part(_head_look, Toon.rounded_box(Vector3(0.035, 0.13, 0.004), 0.0015, 1), Toon.glow(Color.WHITE, 0.3), Vector3(-0.115, 0.08, 0.217))
	glare.rotation.z = -0.5
	glare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_part(_head_look, Toon.rounded_box(Vector3(0.2, 0.11, 0.12), 0.05), shell, Vector3(0, -0.1, 0.2))
	_part(_head_look, Toon.sphere(0.035), visor, Vector3(0, -0.065, 0.262), Vector3(1.3, 1.0, 1.0))

	# Screen eyes: an open "pill" and a happy ^ shape, swapped by mood.
	_eyes.clear()
	_eyes_open.clear()
	_eyes_happy.clear()
	for side: float in [-1.0, 1.0]:
		var eye := _pivot(_head_look, Vector3(0.075 * side, 0.06, 0.218))
		var open := _pivot(eye, Vector3.ZERO)
		_part(open, Toon.capsule(0.03, 0.1), eyes, Vector3.ZERO, Vector3(1.0, 1.0, 0.3))
		var happy := _pivot(eye, Vector3(0, 0.005, 0))
		_part(happy, Toon.capsule(0.017, 0.075), eyes, Vector3(-0.021, 0, 0), Vector3(1.0, 1.0, 0.3), Vector3(0, 0, -0.8))
		_part(happy, Toon.capsule(0.017, 0.075), eyes, Vector3(0.021, 0, 0), Vector3(1.0, 1.0, 0.3), Vector3(0, 0, 0.8))
		happy.visible = false
		_eyes.append(eye)
		_eyes_open.append(open)
		_eyes_happy.append(happy)

	# Floppy ear panels on chrome hinges.
	_ear_l = _pivot(_head_look, Vector3(0.21, 0.13, 0))
	_ear_r = _pivot(_head_look, Vector3(-0.21, 0.13, 0))
	for ear: Node3D in [_ear_l, _ear_r]:
		_part(ear, Toon.rounded_cylinder(0.045, 0.03, 0.01, 16, 2), chrome, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2))
		_part(ear, Toon.rounded_box(Vector3(0.06, 0.22, 0.14), 0.03), accent, Vector3(0, -0.1, 0))

	# Antenna.
	_part(_head_look, Toon.cylinder(0.012, 0.016, 0.16), chrome, Vector3(0.08, 0.28, -0.08))
	_part(_head_look, Toon.sphere(0.035), bulb, Vector3(0.08, 0.37, -0.08))

	# Segmented waggy tail.
	_tail = _pivot(_body, Vector3(0, 0.52, -0.3))
	_tail.rotation.x = -0.6
	_part(_tail, Toon.sphere(0.04), chrome, Vector3.ZERO)
	_part(_tail, Toon.capsule(0.032, 0.14), core, Vector3(0, 0.08, 0))
	_part(_tail, Toon.sphere(0.035), chrome, Vector3(0, 0.15, 0))
	_part(_tail, Toon.sphere(0.055), bulb, Vector3(0, 0.22, 0))

	_build_trail()


func _glossy(color: Color, emission: float, rim: float, specular: float, gloss: float) -> ShaderMaterial:
	var m := Toon.make(color, emission, rim, specular)
	m.set_shader_parameter("gloss", gloss)
	return m


func _build_trail() -> void:
	_trail = CPUParticles3D.new()
	_trail.emitting = false
	_trail.amount = 32
	_trail.lifetime = 0.4
	_trail.local_coords = false
	var dot := SphereMesh.new()
	dot.radius = 0.045
	dot.height = 0.09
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
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_trail.emission_box_extents = Vector3(0.22, 0.01, 0.03)
	_trail.direction = Vector3.DOWN
	_trail.spread = 12.0
	_trail.initial_velocity_min = 1.5
	_trail.initial_velocity_max = 2.5
	_trail.gravity = Vector3.ZERO
	_body.add_child(_trail)
	_trail.position = Vector3(0, 0.3, -0.13)


# --- Animate -------------------------------------------------------------------

func _animate(delta: float, horizontal_speed: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	var t := clampf(horizontal_speed / move_speed, 0.0, 1.0)
	var grounded := is_on_floor()
	_happy_left = maxf(_happy_left - delta, 0.0)
	var happy := _happy_left > 0.0

	if grounded:
		_trot += delta * (5.0 + 12.0 * t)
		var s := sin(_trot) * 0.9 * t
		_legs[0].rotation.x = lerpf(_legs[0].rotation.x, s, k)
		_legs[3].rotation.x = lerpf(_legs[3].rotation.x, s, k)
		_legs[1].rotation.x = lerpf(_legs[1].rotation.x, -s, k)
		_legs[2].rotation.x = lerpf(_legs[2].rotation.x, -s, k)
		var hop := absf(sin(anim_time * 14.0)) * 0.03 if happy and t < 0.2 else 0.0
		_body.position.y = lerpf(_body.position.y, absf(sin(_trot)) * 0.04 * t + hop, k)
	else:
		for i in _legs.size():
			var target := -0.6 if i < 2 else 0.6
			if is_hovering:
				target *= 0.3
			_legs[i].rotation.x = lerpf(_legs[i].rotation.x, target, k)
		_body.position.y = lerpf(_body.position.y, 0.0, k)

	# Curious idle: look around, tilt head, twitch an ear.
	if grounded and t < 0.1:
		_idle_time += delta
	else:
		_idle_time = 0.0
	_look_timer -= delta
	if _look_timer <= 0.0:
		_look_timer = randf_range(1.2, 3.0)
		if _idle_time > 1.0:
			_look_target = Vector2(randf_range(-0.6, 0.6), randf_range(-0.3, 0.3) if randf() < 0.5 else 0.0)
			if randf() < 0.4:
				_ear_twitch = 0.25
		else:
			_look_target = Vector2.ZERO
	if _idle_time <= 1.0:
		_look_target = Vector2.ZERO
	var kl := 1.0 - exp(-6.0 * delta)
	_head_look.rotation.y = lerpf(_head_look.rotation.y, _look_target.x, kl)
	_head_look.rotation.z = lerpf(_head_look.rotation.z, _look_target.y, kl)

	var look := -0.15 if velocity.y > 2.0 else sin(anim_time * 2.0) * 0.05
	_sniff_left = maxf(_sniff_left - delta, 0.0)
	if _sniff_left > 0.0:
		look = 0.45 + sin(anim_time * 40.0) * 0.06
	_head.rotation.x = lerpf(_head.rotation.x, look, k)

	# Ears.
	_ear_twitch = maxf(_ear_twitch - delta, 0.0)
	var ear := 0.3 + sin(anim_time * 3.0) * 0.05
	if not grounded:
		ear = 1.3 + sin(anim_time * 30.0) * 0.2 if is_hovering else 1.2
	elif happy:
		ear = 0.7 + sin(anim_time * 18.0) * 0.15
	var twitch := sin(_ear_twitch * 60.0) * 0.4 if _ear_twitch > 0.0 else 0.0
	_ear_l.rotation.z = lerpf(_ear_l.rotation.z, ear + twitch, k)
	_ear_r.rotation.z = lerpf(_ear_r.rotation.z, -ear, k)

	# Tail wags faster when happy or standing about.
	var wag_speed := 24.0 if happy else (18.0 if t < 0.2 else 10.0)
	var wag_size := 0.9 if happy else 0.7
	_tail.rotation.y = sin(anim_time * wag_speed) * wag_size

	# Jets.
	_trail.emitting = is_hovering
	for jet in _jets:
		jet.visible = is_hovering
		if is_hovering:
			jet.scale = Vector3(1.0, 0.8 + randf() * 0.5, 1.0)

	# Eyes: blink, go wide while hovering, ^ ^ when happy.
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(1.8, 4.0)
		_blink_left = 0.12
	_blink_left = maxf(_blink_left - delta, 0.0)
	var eye_scale := Vector3.ONE
	if is_hovering:
		eye_scale = Vector3(1.15, 1.25, 1.0)
	if _blink_left > 0.0 and not happy:
		eye_scale.y = 0.15
	var ke := 1.0 - exp(-40.0 * delta)
	for i in _eyes.size():
		_eyes_open[i].visible = not happy
		_eyes_happy[i].visible = happy
		_eyes[i].scale = _eyes[i].scale.lerp(eye_scale, ke)
