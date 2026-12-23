class_name PlayableCharacter
extends CharacterBody3D
## Shared platforming controller for the playable characters (Raff and Bud).
## When `player_controlled` is false the character follows its `partner`
## automatically (walks, jumps gaps and ledges, and waits if it gets stuck).

signal jumped
signal landed
## Knocked back by a hazard or a minion. The game scene drops gears for it.
signal hit_taken(from: Vector3)

## A spot on the path a leading character took, for its partner to follow.
## Held relative to the body it was on, so a spot on a lift or the carousel
## moves with it.
class TrailPoint:
	enum Kind { WALK, JUMP, AIR_JUMP }
	var id := 0
	var kind := Kind.WALK
	var on_floor := true
	var body: Node3D
	var local := Vector3.ZERO
	## Where it was when recorded, for when the body is gone (a broken crate).
	var recorded := Vector3.ZERO

	func world() -> Vector3:
		if body != null and is_instance_valid(body) and body.is_inside_tree():
			return body.global_transform * local
		return recorded

## Spacing of trail points on the ground and in the air, and how many to keep.
const TRAIL_STEP := 0.5
const TRAIL_AIR_STEP := 0.7
const TRAIL_MAX := 240

## A hit: how hard it throws the character back and up, how long it has no
## control, and how long after that nothing can hit it again.
const HIT_KNOCKBACK := 7.5
const HIT_LIFT := 6.5
const HIT_STAGGER := 0.5
const HIT_GRACE := 1.8
## How long a character can't be hit after coming back from a fall.
const RESPAWN_SHIELD := 1.5

@export var display_name := "Hero"
@export var hud_color := Color.WHITE
## Label for the on-screen Ability button while this character is played.
@export var ability_label := ""

@export_group("Movement")
@export var move_speed := 7.0
@export var acceleration := 45.0
## Steering in the air while a direction is held.
@export var air_acceleration := 40.0
## Slowing in the air with no direction held, low so a jump keeps its run.
@export var air_drag := 6.0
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
## Height of the ring of stars that circles the head after a hit.
@export var daze_height := 1.9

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
## Where this character has been while leading, oldest first, ids rising by
## one. The partner walks it, jumping where this character jumped.
var trail: Array[TrailPoint] = []
## Where a fall puts the character you control: the level's start until a
## checkpoint lantern is lit. The partner returns to its last safe spot.
var checkpoint := Vector3.ZERO
## Velocity a wind gust adds this physics tick. The gust sets it each tick.
var wind := Vector3.ZERO
## The partner holding this character up, ready to throw it (Raff's clamp),
## or null. While carried it goes where the carrier holds it and does
## nothing of its own.
var carried_by: PlayableCharacter
## Share of the usual speed, lowered while carrying the partner.
var load_factor := 1.0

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
## Id of the next point to reach on the partner's trail, or -1 to pick up
## the trail again from the nearest point.
var _trail_next := -1
var _trail_id := 0

var _blob: MeshInstance3D
var _ring: MeshInstance3D
var _daze: Node3D
var _stagger := 0.0
var _grace := 0.0
## After a respawn, a moment before anything can hit you again.
var _shield := 0.0
var _step_timer := 0.0
var _was_hovering := false
var _puppet_jump_pressed := false
var _action_length := 0.0
## Eases a character that has just been lifted into the carrier's hands.
var _carry_blend := 0.0
## Thrown and not yet landed: no air drag, so the throw carries unless the
## player steers.
var _thrown := false


func _ready() -> void:
	add_to_group("characters")
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_build_visual(visual)
	_safe_position = global_position
	checkpoint = global_position
	_make_blob_shadow()
	_make_daze()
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


## Whether a hazard or minion can hit this character now. Only the
## character you control takes hits (puppets too, for tests): the partner
## can't dodge on its own. Nothing hits during a slam, a hit's grace or a
## celebration.
func can_be_hit() -> bool:
	return (player_controlled or puppet) and not frozen and _grace <= 0.0 \
			and _shield <= 0.0 and air_hold <= 0.0 and dive_speed <= 0.0 and carried_by == null


## Throws the character back and up, away from `from`, and leaves it dazed
## for a moment. Returns false if it couldn't be hit right now.
func take_hit(from: Vector3) -> bool:
	if not can_be_hit():
		return false
	_before_hit()
	var away := global_position - from
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = -get_facing_direction()
	away = away.normalized()
	velocity = away * HIT_KNOCKBACK + Vector3.UP * HIT_LIFT
	_boosted = true
	_stagger = HIT_STAGGER
	_grace = HIT_GRACE
	_yaw = atan2(-away.x, -away.z)
	_squash = Vector3(1.3, 0.75, 1.3)
	play_action("hurt", HIT_STAGGER + 0.2)
	Fx.sparkle(self, global_position + Vector3.UP * daze_height * 0.6, Color(1.0, 0.9, 0.5), 14)
	Sfx.play("hurt", voice_pitch, 0.0, 0.05)
	hit_taken.emit(from)
	return true


## Override to let go of anything before a hit throws the character.
func _before_hit() -> void:
	pass


## Seconds left before this character can be hit again.
func grace_left() -> float:
	return _grace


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
	_trail_next = -1
	# A new leader starts a new trail from where it stands.
	trail.clear()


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
	if carried_by != null:
		_ride_carrier(delta)
		return
	var move_dir := Vector3.ZERO
	var jump_pressed := false
	var jump_held := false
	_stagger = maxf(_stagger - delta, 0.0)
	_grace = maxf(_grace - delta, 0.0)
	_shield = maxf(_shield - delta, 0.0)
	if frozen or anchored or _stagger > 0.0:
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
		_start_jump(jump_velocity, false, move_dir)
	elif jump_pressed and not on_floor and _air_jumps_left > 0:
		_air_jumps_left -= 1
		_start_jump(air_jump_velocity, true, move_dir)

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
		var target := move_dir * move_speed * _speed_mult * load_factor + wind
		var steering := move_dir.length_squared() > 0.001
		var accel := air_acceleration if steering else (0.0 if _thrown else air_drag)
		if on_floor:
			accel = acceleration if steering else friction
		if _stagger > 0.0:
			# Thrown by a hit: the knockback carries on with little drag.
			accel = air_drag
		hvel = hvel.move_toward(target, accel * delta)
		velocity.x = hvel.x
		velocity.z = hvel.z
		if hvel.length() > 0.3:
			_yaw = lerp_angle(_yaw, atan2(hvel.x, hvel.z), 1.0 - exp(-turn_speed * delta))

	var fall_speed := velocity.y
	move_and_slide()

	var now_on_floor := is_on_floor()
	if now_on_floor or is_on_wall():
		_thrown = false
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
	_update_daze(delta)
	wind = Vector3.ZERO
	if player_controlled or puppet:
		_record_trail(TrailPoint.Kind.WALK, now_on_floor)

	if now_on_floor and get_platform_velocity().length() < 0.05:
		_safe_timer += delta
		if _safe_timer > 0.35:
			_safe_position = global_position
	else:
		_safe_timer = 0.0

	if global_position.y < kill_height:
		_respawn()

	_update_visual(delta, hvel.length())


# --- Carrying ------------------------------------------------------------------

## Where a character this one carries is held, in world space. Override for
## a character that can carry.
func carry_point() -> Vector3:
	return global_position + Vector3.UP * 2.0


## Whether the partner can pick this character up right now. Override to
## refuse while busy.
func can_be_lifted() -> bool:
	return is_on_floor() and not anchored and not frozen and carried_by == null and _stagger <= 0.0


## Picked up by `carrier`, who holds it until it's thrown or set down.
func lift_by(carrier: PlayableCharacter) -> void:
	carried_by = carrier
	_carry_blend = 0.0
	velocity = Vector3.ZERO
	is_hovering = false
	_trail_next = -1
	_ai_wait = 0.0
	_ai_stuck = 0.0
	_squash = Vector3(0.8, 1.2, 0.8)


## Let go of in mid-air at `launch_velocity`, as a throw does. It can hover
## on the way down.
func launch(launch_velocity: Vector3) -> void:
	carried_by = null
	velocity = launch_velocity
	_boosted = true
	_thrown = true
	_coyote = 0.0
	_jump_buffer = 0.0
	_air_jumps_left = max_air_jumps
	_hover_left = hover_duration
	_was_on_floor = false
	_squash = Vector3(0.75, 1.3, 0.75)
	_spin = TAU


## Put down at `pos`, no longer carried.
func set_down(pos: Vector3) -> void:
	carried_by = null
	global_position = pos
	velocity = Vector3.ZERO
	_squash = Vector3(1.2, 0.8, 1.2)
	_safe_position = pos
	reset_physics_interpolation()


## Held up by the carrier: no walking, gravity or AI, just following its
## hands and turning with it.
func _ride_carrier(delta: float) -> void:
	_carry_blend = minf(_carry_blend + delta / 0.18, 1.0)
	global_position = global_position.lerp(carried_by.carry_point(), _carry_blend)
	velocity = Vector3.ZERO
	_yaw = carried_by._yaw
	_stagger = 0.0
	is_hovering = false
	_was_on_floor = false
	wind = Vector3.ZERO
	_update_blob_shadow()
	_update_daze(delta)
	_update_visual(delta, 0.0)


func _start_jump(strength: float, air_jump: bool, move_dir: Vector3) -> void:
	if player_controlled or puppet:
		_record_trail(TrailPoint.Kind.AIR_JUMP if air_jump else TrailPoint.Kind.JUMP, not air_jump)
	velocity.y = strength
	# Take off the way the stick or keys point, at full speed, so pressing a
	# direction and jump together carries the jump there. A faster run keeps
	# its speed and turns to match. An air jump can change direction.
	if move_dir.length_squared() > 0.001:
		var want := move_dir * move_speed * _speed_mult * load_factor
		var hvel := Vector3(velocity.x, 0.0, velocity.z)
		if hvel.length() > want.length() and not air_jump:
			want = want.normalized() * hvel.length()
		velocity.x = want.x
		velocity.z = want.z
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


## Three stars that circle the head while a hit's grace lasts. Built here so
## both characters get them.
func _make_daze() -> void:
	_daze = Node3D.new()
	_daze.position = Vector3.UP * daze_height
	_daze.top_level = false
	add_child(_daze)
	var mat := Toon.glow(Color(1.0, 0.85, 0.35))
	for i in 3:
		var a := TAU * i / 3.0
		var star := MeshInstance3D.new()
		star.mesh = Toon.star(0.07, 0.03, 0.03)
		star.material_override = mat
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.position = Vector3(cos(a) * 0.32, 0.0, sin(a) * 0.32)
		_daze.add_child(star)
	_daze.visible = false


func _update_daze(delta: float) -> void:
	_daze.visible = _grace > 0.0
	if _daze.visible:
		_daze.rotation.y += delta * 6.0
		var s := minf(_grace / 0.3, 1.0)
		_daze.scale = Vector3.ONE * s


func _make_blob_shadow() -> void:
	var dark := Color(0.08, 0.04, 0.16)
	var shade := Gradient.new()
	shade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	shade.colors = PackedColorArray([Color(dark, 0.62), Color(dark, 0.5), Color(dark, 0.0)])
	_blob = _ground_mark(shade, blob_shadow_size)
	var warm := Color(1.0, 0.86, 0.6)
	var ring := Gradient.new()
	ring.offsets = PackedFloat32Array([0.0, 0.66, 0.78, 0.9, 1.0])
	ring.colors = PackedColorArray([Color(warm, 0.0), Color(warm, 0.0), Color(warm, 0.9), Color(warm, 0.0), Color(warm, 0.0)])
	_ring = _ground_mark(ring, blob_shadow_size * 1.15)


## A flat disc drawn with `gradient` from its centre out, kept on the ground
## under the character.
func _ground_mark(gradient: Gradient, size: float) -> MeshInstance3D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = gradient
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = tex
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	var mark := MeshInstance3D.new()
	mark.mesh = plane
	mark.material_override = mat
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.top_level = true
	add_child(mark)
	return mark


## A dark round shadow straight under the character, and under the one being
## played a ring that shows while it's in the air, so landings are easy to
## judge when the sun's shadow falls off to the side.
func _update_blob_shadow() -> void:
	var from := global_position + Vector3.UP * 0.2
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 30.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_blob.visible = false
		_ring.visible = false
		return
	var hit_pos: Vector3 = hit.position
	var height := global_position.y - hit_pos.y
	var factor := clampf(1.0 - height / 12.0, 0.6, 1.0)
	_blob.visible = true
	_blob.global_position = hit_pos + Vector3.UP * 0.03
	_blob.scale = Vector3(factor, 1.0, factor)
	_blob.transparency = (1.0 - factor) * 0.5
	var lift := smoothstep(0.35, 1.2, height) if player_controlled else 0.0
	_ring.visible = lift > 0.0
	_ring.global_position = hit_pos + Vector3.UP * 0.04
	_ring.transparency = 1.0 - lift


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
	global_position = (checkpoint if player_controlled else _safe_position) + Vector3.UP * 0.5
	velocity = Vector3.ZERO
	if air_hold > 0.0 or dive_speed > 0.0:
		action = ""
	air_hold = 0.0
	dive_speed = 0.0
	_squash = Vector3.ONE * 0.2
	_stagger = 0.0
	_shield = RESPAWN_SHIELD
	reset_physics_interpolation()
	Fx.dust(self, global_position, 10, true)
	_sfx("pop")
	_trail_next = -1
	if not player_controlled:
		# Don't keep leaping after the partner into the same hole.
		_start_waiting()


## Teleport to a spot and treat it as safe ground (used for level spawns).
## It becomes the checkpoint too, until a lantern is lit.
func place_at(pos: Vector3) -> void:
	global_position = pos
	_safe_position = pos
	checkpoint = pos
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _start_waiting() -> void:
	_ai_stuck = 0.0
	_ai_wait = 4.0
	if partner != null and partner.player_controlled:
		get_tree().call_group("hud", "show_waiting", display_name)


# --- Follow AI -------------------------------------------------------------
# The leader records a trail of where it walked and where it jumped. The
# follower walks that trail and jumps where the leader jumped, once its own
# jump can reach the leader's landing spot. With no trail to walk it heads
# straight for the leader.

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
			_trail_next = -1
		else:
			_ai_jump_held = false
			return

	var waiting_for_ride := false
	var point := _trail_target(dist, to.y)
	if point != null:
		waiting_for_ride = _follow_trail(point)
	elif to.length() <= teleport_distance:
		_chase(to, flat, dist)
	if dist > catch_up_distance and _ai_move.length() > 0.1:
		_speed_mult = 1.25
	_ai_jump_held = _ai_hold_timer > 0.0 or _ai_jump_pressed

	# Give up and wait if we're stuck for a while, but not while riding a
	# lift or platform, or waiting at the edge for one to come back.
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if waiting_for_ride or (is_on_floor() and _moves(_floor_body())):
		_ai_stuck = 0.0
	elif dist > follow_distance * 2.0 and (hspeed < 0.8 or absf(to.y) > 3.0):
		_ai_stuck += delta
	else:
		_ai_stuck = 0.0
	if _ai_stuck > 2.5:
		_start_waiting()


## Adds a point to this character's trail: a jump or air jump, or a step
## along the way once it has moved far enough from the last point, or
## stepped onto another body, or left or reached the ground.
func _record_trail(kind: TrailPoint.Kind, on_floor: bool) -> void:
	var here := global_position
	var body := _floor_body() if on_floor else null
	if kind == TrailPoint.Kind.WALK and not trail.is_empty():
		var last := trail[trail.size() - 1]
		var step := TRAIL_STEP if on_floor else TRAIL_AIR_STEP
		if on_floor == last.on_floor and body == last.body and last.world().distance_to(here) < step:
			return
	var p := TrailPoint.new()
	_trail_id += 1
	p.id = _trail_id
	p.kind = kind
	p.on_floor = on_floor
	p.body = body
	p.recorded = here
	p.local = body.global_transform.affine_inverse() * here if body != null else here
	trail.append(p)
	if trail.size() > TRAIL_MAX:
		trail.pop_front()


## The body under the character's feet, if it's standing on one.
func _floor_body() -> Node3D:
	# What the last move landed on, which holds at a rounded edge where a ray
	# straight down would miss.
	if is_on_floor():
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_normal().y > 0.6:
				return c.get_collider() as Node3D
	var from := global_position + Vector3.UP * 0.2
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.6, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	return hit["collider"] as Node3D


## The next point to head for on the partner's trail, moving on past any
## already reached. Null when there's no trail or the follower has caught up.
func _trail_target(leader_dist: float, leader_dy: float) -> TrailPoint:
	var pts := partner.trail
	if pts.is_empty():
		return null
	var first := pts[0].id
	var last := pts[pts.size() - 1].id
	if leader_dist < follow_distance and absf(leader_dy) < 1.0 and partner.is_on_floor():
		# Close enough: stay put, and pick the trail up from the next point
		# the leader records, which may be a jump.
		_trail_next = last + 1
		return null
	if _trail_next < first or _trail_next > last + 1:
		_trail_next = _nearest_trail_id(pts)
	var here := global_position
	var grounded := is_on_floor() or _coyote > 0.0
	for step in 12:
		if _trail_next > last:
			return null
		var p := pts[_trail_next - first]
		# A takeoff spot is passed only by jumping from it (see _follow_trail).
		if p.kind == TrailPoint.Kind.JUMP and grounded:
			return p
		if p.kind == TrailPoint.Kind.AIR_JUMP and not grounded:
			return p
		# In the air, aim to come down where the leader did, not past it.
		if p.on_floor and not grounded:
			return p
		var w := p.world()
		var off := Vector2(w.x - here.x, w.z - here.z)
		var reached := off.length() < 0.5 and (absf(w.y - here.y) < 1.2 or not p.on_floor)
		if not reached and _trail_next < last:
			# Passed it: it lies behind, on the way to the point after.
			var q := pts[_trail_next - first + 1].world()
			reached = off.length() < 1.5 and off.dot(Vector2(q.x - w.x, q.z - w.z)) < 0.0
		if not reached:
			return p
		_trail_next += 1
	return pts[_trail_next - first] if _trail_next <= last else null


## The trail point nearest the follower, counting height double.
func _nearest_trail_id(pts: Array[TrailPoint]) -> int:
	var best := pts[pts.size() - 1].id
	var best_d := INF
	for p in pts:
		var off := p.world() - global_position
		var d := Vector2(off.x, off.z).length() + absf(off.y) * 2.0
		if d < best_d:
			best_d = d
			best = p.id
	return best


## The first point from `from_id` on where the leader was on the ground.
func _trail_landing(from_id: int) -> TrailPoint:
	var pts := partner.trail
	if pts.is_empty():
		return null
	for i in range(maxi(from_id - pts[0].id, 0), pts.size()):
		if pts[i].on_floor:
			return pts[i]
	return null


## Whether a full jump from here, with any air jumps and hover, can land
## `gap` away (up is positive). Errs short, so the follower would rather
## wait than fall.
func _can_reach(gap: Vector3) -> bool:
	var rise_time := jump_velocity / gravity
	var top := jump_velocity * jump_velocity / (2.0 * gravity)
	for i in max_air_jumps:
		rise_time += air_jump_velocity / gravity
		top += air_jump_velocity * air_jump_velocity / (2.0 * gravity)
	if gap.y > top - 0.15:
		return false
	var flight := rise_time + sqrt(2.0 * (top - gap.y) / (gravity * fall_gravity_multiplier))
	if can_hover:
		flight += hover_duration
	return Vector2(gap.x, gap.z).length() <= move_speed * flight * 0.9


## Heads for trail point `p`, jumping where the leader jumped. Returns true
## while it stands at a takeoff spot waiting for a moving landing spot to
## come back in reach.
func _follow_trail(p: TrailPoint) -> bool:
	var here := global_position
	var w := p.world()
	var flat := Vector3(w.x - here.x, 0.0, w.z - here.z)
	var d := flat.length()
	var grounded := is_on_floor() or _coyote > 0.0
	if d > 0.05:
		_ai_move = flat / d
	if p.kind == TrailPoint.Kind.JUMP and grounded:
		# Jump at the leader's takeoff spot, at the edge if the follower's
		# line reaches it first, or from wherever it has walked on to past
		# the takeoff spot.
		if d < 0.6 or not _ground_ahead(_ai_move, 0.45) or _past_takeoff(p):
			return _jump_after(p.id + 1)
		return false
	if p.kind == TrailPoint.Kind.AIR_JUMP and not grounded:
		if d < 0.9 and _air_jumps_left > 0 and _ai_cooldown <= 0.0:
			_ai_jump_pressed = true
			_ai_cooldown = 0.25
			_trail_next = p.id + 1
	if grounded:
		if _ground_ahead(_ai_move, 0.6):
			return false
		# At an edge. Step off if the way on is lower down. If it's in the
		# air, the leader jumped from about here, so jump after it. If it's
		# a spot on the ground across a gap, that ground has moved away (a
		# lift), so wait for it.
		var landing := _trail_landing(_trail_next)
		var land := landing.world() if landing != null else w
		if land.y < here.y - 0.6:
			return false
		if not p.on_floor:
			return _jump_after(_trail_next)
		_ai_move = Vector3.ZERO
		return _moves(p.body)
	# In the air. Hold jump while rising for the full height, and while
	# falling only if coming down short of the landing (Bud hovers), when an
	# air jump goes too. Ease off into the landing so as not to overshoot it.
	var landing := _trail_landing(_trail_next)
	var land := landing.world() if landing != null else w
	var short := Vector2(land.x - here.x, land.z - here.z).length()
	var rising := velocity.y > 0.0
	var drop := here.y - land.y
	var air_time := 0.0
	if rising:
		air_time = velocity.y / gravity
		drop += velocity.y * velocity.y / (2.0 * gravity)
	air_time += sqrt(maxf(drop, 0.0) * 2.0 / (gravity * fall_gravity_multiplier))
	var falling_short := short > move_speed * air_time + 0.3
	if rising or falling_short:
		_ai_hold_timer = maxf(_ai_hold_timer, 0.1)
	if not rising and falling_short and _air_jumps_left > 0 and _ai_cooldown <= 0.0:
		_ai_jump_pressed = true
		_ai_cooldown = 0.4
	if landing == p and d < 1.2:
		_ai_move *= maxf(d / 1.2, 0.2)
	return false


## Jumps toward the leader's next landing spot on the trail after `from_id`
## if a full jump can reach it. If it's only too far, walks on toward it
## while there's ground, to jump from the edge; otherwise stands still.
## Returns true if it's waiting for a moving landing spot to come back in
## reach.
func _jump_after(from_id: int) -> bool:
	var landing := _trail_landing(from_id)
	if landing == null:
		# The leader hasn't come down yet.
		_ai_move = Vector3.ZERO
		return false
	var gap := landing.world() - global_position
	if not _can_reach(gap):
		var toward := Vector3(gap.x, 0.0, gap.z).normalized()
		if _can_reach(Vector3(0.0, gap.y, 0.0)) and toward != Vector3.ZERO and _ground_ahead(toward, 0.45):
			_ai_move = toward
			return false
		_ai_move = Vector3.ZERO
		return _moves(landing.body)
	_ai_jump_pressed = true
	_ai_cooldown = 0.25
	_trail_next = from_id
	_ai_move = Vector3(gap.x, 0.0, gap.z).normalized()
	return false


## Whether the follower has walked on past the leader's takeoff spot `p`,
## toward where the leader landed.
func _past_takeoff(p: TrailPoint) -> bool:
	var landing := _trail_landing(p.id + 1)
	if landing == null:
		return false
	var land := landing.world()
	var here := global_position
	var from := p.world()
	return Vector2(land.x - here.x, land.z - here.z).length() < Vector2(land.x - from.x, land.z - from.z).length() - 0.1


## Whether `body` can move: a lift, shuttle or carousel, which the follower
## waits for rather than giving up.
static func _moves(body: Node3D) -> bool:
	if body == null or not is_instance_valid(body):
		return false
	return body is AnimatableBody3D or not (body is StaticBody3D)


## Heads straight for the leader, jumping at walls, ledges and gaps.
func _chase(to: Vector3, flat: Vector3, dist: float) -> void:
	if dist > follow_distance:
		var urgency := clampf((dist - follow_distance) / 2.0, 0.35, 1.0)
		_ai_move = flat / dist * urgency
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
	_trail_next = -1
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
