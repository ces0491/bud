class_name PlayableCharacter
extends CharacterBody3D
## Shared platforming controller for the playable characters (Raff and Bud).
## When `player_controlled` is false the character follows its `partner`
## automatically (walks, jumps gaps and ledges, and waits if it gets stuck).

signal jumped
signal landed

@export var display_name := "Hero"
@export var hud_color := Color.WHITE
## Label for the on-screen Ability button while this character is played.
@export var ability_label := ""

@export_group("Movement")
@export var move_speed := 7.0
@export var acceleration := 45.0
@export var air_acceleration := 24.0
@export var friction := 60.0
@export var turn_speed := 14.0

@export_group("Jumping")
@export var jump_velocity := 9.0
@export var air_jump_velocity := 7.5
@export var max_air_jumps := 0
@export var gravity := 24.0
@export var fall_gravity_multiplier := 1.6
## Extra gravity when jump is released early, for short hops.
@export var short_hop_gravity_multiplier := 2.2
@export var max_fall_speed := 30.0
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.14

@export_group("Hover")
@export var can_hover := false
@export var hover_duration := 1.2
@export var hover_fall_speed := -0.6

@export_group("Follow AI")
@export var follow_distance := 2.2
@export var catch_up_distance := 6.0
@export var teleport_distance := 18.0

@export_group("Juice")
## Pitch multiplier for this character's sounds (Bud squeaks higher).
@export var voice_pitch := 1.0
@export var blob_shadow_size := 0.9

@export_group("")
@export var kill_height := -15.0

var partner: PlayableCharacter
var player_controlled := false
## When true the character ignores input and AI (e.g. during a celebration).
var frozen := false
## Held in place, as Bud is while plugged into a socket: no walking or
## jumping, from input or the follow AI, until it's cleared.
var anchored := false
## When true, movement and jump come from the puppet fields below instead of
## the player or the follow AI. Used by the showcase and for scripted moments.
var puppet := false
var puppet_move := Vector3.ZERO
var puppet_jump_held := false
var visual: Node3D
var is_hovering := false
var jump_is_held := false
var anim_time := 0.0

## The one-off animation playing, if any: "signature", "victory" or "ko".
var action := ""
var action_time := 0.0
## Forces a facial expression by name (see each character's list); empty for automatic.
var expression_override := ""
## Skips idle fidgets and glances, e.g. for close-ups.
var hold_still := false
## Ids of the parts (see Parts) found so far. Characters start with all of
## them; the game scene calls apply_parts() with the profile's.
var parts: Array[String] = []
## Seconds left to hang still in mid-air, ignoring gravity and steering.
var air_hold := 0.0
## While above zero, the character drops straight down at this speed with no
## steering, and _on_dive_landed() runs when it lands. Raff's slam uses both.
var dive_speed := 0.0

var _yaw := PI
var _spin := 0.0
var _squash := Vector3.ONE
var _coyote := 0.0
var _jump_buffer := 0.0
var _air_jumps_left := 0
var _hover_left := 0.0
var _boosted := false
var _was_on_floor := true
var _safe_position := Vector3.ZERO
var _safe_timer := 0.0
var _speed_mult := 1.0

var _ai_move := Vector3.ZERO
var _ai_jump_pressed := false
var _ai_jump_held := false
var _ai_hold_timer := 0.0
var _ai_cooldown := 0.0
var _ai_stuck := 0.0
var _ai_wait := 0.0

var _blob: MeshInstance3D
var _step_timer := 0.0
var _was_hovering := false
var _puppet_jump_pressed := false
var _action_length := 0.0


func _ready() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_build_visual(visual)
	_safe_position = global_position
	_make_blob_shadow()
	apply_parts(Parts.ids())


func apply_parts(owned: Array[String]) -> void:
	parts = owned.duplicate()
	_on_parts_changed()


func has_part(id: String) -> bool:
	return parts.has(id)


## Override to turn abilities and pieces of the model on or off to match `parts`.
func _on_parts_changed() -> void:
	pass


## Override to react to landing from a dive (see `dive_speed`).
func _on_dive_landed() -> void:
	pass


## What the touch ability button says right now. Override when it depends
## on where the character is.
func current_ability_label() -> String:
	return ability_label


## Override in subclasses to build the character's look.
func _build_visual(_root: Node3D) -> void:
	pass


## Override in subclasses for procedural animation (called every physics tick).
func _animate(_delta: float, _horizontal_speed: float) -> void:
	pass


## The character's signature move. Override in subclasses.
func signature() -> void:
	pass


## Plays a one-off animation for `length` seconds. Subclasses read `action`
## and `action_time` in `_animate()`.
func play_action(action_name: String, length: float) -> void:
	action = action_name
	action_time = 0.0
	_action_length = length


## Victory pose, e.g. at the goal.
func victory() -> void:
	play_action("victory", 2.0)


## Knocked out for a moment, then back up.
func knock_out() -> void:
	play_action("ko", 2.4)


## Makes a puppet character jump on its next physics tick.
func puppet_jump() -> void:
	_puppet_jump_pressed = true


func rebuild_visual() -> void:
	for child in visual.get_children():
		child.queue_free()
	_build_visual(visual)
	_on_parts_changed()


func set_player_controlled(value: bool) -> void:
	player_controlled = value
	_ai_move = Vector3.ZERO
	_ai_stuck = 0.0
	_ai_wait = 0.0


func set_facing(yaw: float) -> void:
	_yaw = yaw


## Quick squash-and-stretch, e.g. when the look changes.
func pop() -> void:
	_squash = Vector3(1.2, 0.8, 1.2)


func get_facing_direction() -> Vector3:
	return Vector3(sin(_yaw), 0.0, cos(_yaw))


func bounce(strength: float) -> void:
	velocity.y = strength
	_boosted = true
	_coyote = 0.0
	_jump_buffer = 0.0
	_air_jumps_left = max_air_jumps
	_hover_left = hover_duration
	_squash = Vector3(0.7, 1.4, 0.7)
	_spin = TAU


## A happy little hop, used when you switch to this character.
func celebrate() -> void:
	if is_on_floor():
		velocity.y = 5.0
		_boosted = true
	_spin = TAU
	_squash = Vector3(0.8, 1.25, 0.8)


func _physics_process(delta: float) -> void:
	var move_dir := Vector3.ZERO
	var jump_pressed := false
	var jump_held := false
	if frozen or anchored:
		_speed_mult = 1.0
	elif puppet:
		_speed_mult = 1.0
		move_dir = puppet_move
		jump_pressed = _puppet_jump_pressed
		jump_held = puppet_jump_held or _puppet_jump_pressed
		_puppet_jump_pressed = false
	elif player_controlled:
		_speed_mult = 1.0
		move_dir = _get_player_move()
		jump_pressed = Input.is_action_just_pressed("jump")
		jump_held = Input.is_action_pressed("jump")
	else:
		_update_follow_ai(delta)
		move_dir = _ai_move
		jump_pressed = _ai_jump_pressed
		jump_held = _ai_jump_held
	jump_is_held = jump_held

	var on_floor := is_on_floor()
	if on_floor:
		_coyote = coyote_time
		_air_jumps_left = max_air_jumps
		_hover_left = hover_duration
	else:
		_coyote = maxf(_coyote - delta, 0.0)
	_jump_buffer = jump_buffer_time if jump_pressed else maxf(_jump_buffer - delta, 0.0)

	var diving := air_hold > 0.0 or dive_speed > 0.0
	if diving:
		_jump_buffer = 0.0
	elif _jump_buffer > 0.0 and _coyote > 0.0:
		_start_jump(jump_velocity, false)
	elif jump_pressed and not on_floor and _air_jumps_left > 0:
		_air_jumps_left -= 1
		_start_jump(air_jump_velocity, true)

	# Gravity, short hops and hovering.
	is_hovering = false
	if air_hold > 0.0:
		air_hold -= delta
		velocity = Vector3.ZERO
	elif dive_speed > 0.0:
		velocity = Vector3(0.0, -dive_speed, 0.0)
	elif not on_floor:
		var g := gravity
		if velocity.y < 0.0:
			g *= fall_gravity_multiplier
			_boosted = false
		elif not jump_held and not _boosted:
			g *= short_hop_gravity_multiplier
		velocity.y -= g * delta
		if can_hover and jump_held and velocity.y < 0.0 and _hover_left > 0.0:
			is_hovering = true
			_hover_left -= delta
			velocity.y = move_toward(velocity.y, hover_fall_speed, 90.0 * delta)
		velocity.y = maxf(velocity.y, -max_fall_speed)

	# Horizontal movement.
	var hvel := Vector3(velocity.x, 0.0, velocity.z)
	if not diving:
		var target := move_dir * move_speed * _speed_mult
		var accel := air_acceleration
		if on_floor:
			accel = acceleration if move_dir.length_squared() > 0.001 else friction
		hvel = hvel.move_toward(target, accel * delta)
		velocity.x = hvel.x
		velocity.z = hvel.z
		if hvel.length() > 0.3:
			_yaw = lerp_angle(_yaw, atan2(hvel.x, hvel.z), 1.0 - exp(-turn_speed * delta))

	var fall_speed := velocity.y
	move_and_slide()

	var now_on_floor := is_on_floor()
	if now_on_floor and dive_speed > 0.0 and air_hold <= 0.0:
		dive_speed = 0.0
		_on_dive_landed()
	if now_on_floor and not _was_on_floor:
		_squash = Vector3(1.3, 0.7, 1.3)
		if fall_speed < -7.0:
			Fx.dust(self, global_position, 10, true)
			_sfx("land")
		elif fall_speed < -2.5:
			Fx.dust(self, global_position, 4, true)
		landed.emit()
	_was_on_floor = now_on_floor

	# Little dust puffs while running.
	if now_on_floor and hvel.length() > 3.5:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.24
			Fx.dust(self, global_position, 2)

	if is_hovering and not _was_hovering:
		_sfx("whoosh")
	_was_hovering = is_hovering
	_update_blob_shadow()

	if now_on_floor and get_platform_velocity().length() < 0.05:
		_safe_timer += delta
		if _safe_timer > 0.35:
			_safe_position = global_position
	else:
		_safe_timer = 0.0

	if global_position.y < kill_height:
		_respawn()

	_update_visual(delta, hvel.length())


func _start_jump(strength: float, air_jump: bool) -> void:
	velocity.y = strength
	_coyote = 0.0
	_jump_buffer = 0.0
	_boosted = false
	_squash = Vector3(0.75, 1.3, 0.75)
	if air_jump:
		_spin = TAU
		Fx.sparkle(self, global_position + Vector3.UP * 0.3, Color(1.0, 0.95, 0.7), 10)
		_sfx("air_jump")
	else:
		Fx.dust(self, global_position, 5)
		_sfx("jump")
	jumped.emit()


func _sfx(sound_name: String) -> void:
	# The AI-controlled partner is a bit quieter so the player's own actions stand out.
	Sfx.play(sound_name, voice_pitch, 0.0 if player_controlled else -8.0)


func _make_blob_shadow() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.2, 0.1, 0.35, 0.4), Color(0.2, 0.1, 0.35, 0.3), Color(0.2, 0.1, 0.35, 0.0)])
	tex.gradient = g
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = tex
	var plane := PlaneMesh.new()
	plane.size = Vector2(blob_shadow_size, blob_shadow_size)
	_blob = MeshInstance3D.new()
	_blob.mesh = plane
	_blob.material_override = mat
	_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blob.top_level = true
	add_child(_blob)


## Soft round shadow under the character so jumps are easy to judge.
func _update_blob_shadow() -> void:
	var from := global_position + Vector3.UP * 0.2
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_blob.visible = false
		return
	_blob.visible = true
	var hit_pos: Vector3 = hit.position
	var height := global_position.y - hit_pos.y
	var factor := clampf(1.0 - height / 8.0, 0.35, 1.0)
	_blob.global_position = hit_pos + Vector3.UP * 0.03
	_blob.scale = Vector3(factor, 1.0, factor)
	_blob.transparency = 1.0 - factor


func _get_player_move() -> Vector3:
	var raw := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3(raw.x, 0.0, raw.y)
	var forward := -cam.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var dir := right * raw.x - forward * raw.y
	return dir.limit_length(1.0)


func _update_visual(delta: float, horizontal_speed: float) -> void:
	anim_time += delta
	_squash = _squash.lerp(Vector3.ONE, 1.0 - exp(-10.0 * delta))
	_spin = maxf(_spin - TAU * delta / 0.45, 0.0)
	visual.scale = _squash
	visual.rotation.y = _yaw + _spin
	if action != "":
		action_time += delta
		if action_time >= _action_length:
			action = ""
	_animate(delta, horizontal_speed)


func _respawn() -> void:
	global_position = _safe_position + Vector3.UP * 0.5
	velocity = Vector3.ZERO
	if air_hold > 0.0 or dive_speed > 0.0:
		action = ""
	air_hold = 0.0
	dive_speed = 0.0
	_squash = Vector3.ONE * 0.2
	reset_physics_interpolation()
	Fx.dust(self, global_position, 10, true)
	_sfx("pop")
	if not player_controlled:
		# Don't keep leaping after the partner into the same hole.
		_start_waiting()


## Teleport to a spot and treat it as safe ground (used for level spawns).
func place_at(pos: Vector3) -> void:
	global_position = pos
	_safe_position = pos
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _start_waiting() -> void:
	_ai_stuck = 0.0
	_ai_wait = 4.0
	if partner != null and partner.player_controlled:
		get_tree().call_group("hud", "show_waiting", display_name)


# --- Follow AI -------------------------------------------------------------

func _update_follow_ai(delta: float) -> void:
	_ai_move = Vector3.ZERO
	_ai_jump_pressed = false
	_speed_mult = 1.0
	_ai_cooldown = maxf(_ai_cooldown - delta, 0.0)
	_ai_hold_timer = maxf(_ai_hold_timer - delta, 0.0)
	if partner == null:
		_ai_jump_held = false
		return

	var to := partner.global_position - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	var dist := flat.length()

	# Waiting: the partner couldn't follow (gate, high wall, gap). Stay put
	# until the leader comes back, then try again after a moment.
	if _ai_wait > 0.0:
		_ai_wait -= delta
		if dist < follow_distance * 2.0 and absf(to.y) < 1.5:
			_ai_wait = 0.0
		else:
			_ai_jump_held = false
			return
	if to.length() > teleport_distance:
		_ai_jump_held = false
		return

	if dist > follow_distance:
		var urgency := clampf((dist - follow_distance) / 2.0, 0.35, 1.0)
		_ai_move = flat / dist * urgency
		if dist > catch_up_distance:
			_speed_mult = 1.25

	var moving := _ai_move.length() > 0.1
	if is_on_floor():
		if moving and _ai_cooldown <= 0.0:
			var wants_jump := false
			if is_on_wall():
				wants_jump = true
			elif to.y > 0.8 and dist < 5.0:
				wants_jump = true
			elif to.y > -1.0 and not _ground_ahead(_ai_move.normalized(), 0.9):
				wants_jump = true
			if wants_jump:
				_ai_jump_pressed = true
				_ai_hold_timer = 0.6
				_ai_cooldown = 0.5
	elif moving and to.y > -0.5:
		# Keep holding jump to cross gaps (hover), and air-jump when falling.
		if velocity.y < 0.0 and _air_jumps_left > 0 and _ai_cooldown <= 0.0:
			_ai_jump_pressed = true
			_ai_cooldown = 0.5
		_ai_hold_timer = maxf(_ai_hold_timer, 0.1)
	_ai_jump_held = _ai_hold_timer > 0.0 or _ai_jump_pressed

	# Give up and pop next to the partner if we're stuck for a while.
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if dist > follow_distance * 2.0 and (hspeed < 0.8 or absf(to.y) > 3.0):
		_ai_stuck += delta
	else:
		_ai_stuck = 0.0
	if _ai_stuck > 2.5:
		_start_waiting()


func _ground_ahead(dir: Vector3, distance: float) -> bool:
	var from := global_position + Vector3.UP * 0.5 + dir * distance
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty()


func _teleport_to_partner() -> void:
	var behind := partner.global_position - partner.get_facing_direction() * 1.0
	var query := PhysicsRayQueryParameters3D.create(behind + Vector3.UP * 1.0, behind + Vector3.DOWN * 2.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var spot := behind if not hit.is_empty() else partner.global_position
	global_position = spot + Vector3.UP * 0.2
	velocity = Vector3.ZERO
	_yaw = partner._yaw
	_squash = Vector3.ONE * 0.15
	_ai_stuck = 0.0
	_ai_wait = 0.0
	_safe_position = global_position
	reset_physics_interpolation()
	Fx.dust(self, global_position, 8, true)
	_sfx("pop")


# --- Visual helpers ----------------------------------------------------------

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3,
		scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


## A part whose local +Y axis points along `dir`, with its base at `base`
## (for cones and spikes built on the Y axis).
func _spike(parent: Node3D, mesh: Mesh, mat: Material, base: Vector3, dir: Vector3, length: float) -> MeshInstance3D:
	var d := dir.normalized()
	var mi := _part(parent, mesh, mat, base + d * length * 0.5)
	mi.basis = Basis(Quaternion(Vector3.UP, d))
	return mi


## Eases a joint's rotation toward a target.
static func _drive(joint: Node3D, target: Vector3, weight: float) -> void:
	joint.rotation = joint.rotation.lerp(target, weight)
