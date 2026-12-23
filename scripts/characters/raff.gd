class_name Raff
extends PlayableCharacter
## Raff, the scavenger. Twelve, and used to working alone, salvaging whatever
## the Stormfair leaves behind. Oversized flight jacket with a popped
## shearling collar, a long orange scarf, and a salvaged brass gauntlet on his
## right arm. The gauntlet is his signature move: a heavy punch. With the high
## striker's weight bolted on (the "slam" part), punching in mid-air slams him
## straight down onto whatever's below. With a gondola clamp on it (the
## "clamp" part), the gauntlet lifts Bud overhead, and the next press throws
## him.

## Bud has been thrown, and the game scene hands the controls to him.
signal threw_partner

const SKIN := Color(0.8, 0.57, 0.42)
const PLASTER := Color(0.95, 0.82, 0.66)
const HAIR := Color(0.09, 0.08, 0.12)
const JACKET := Color(0.11, 0.34, 0.38)
const JACKET_DARK := Color(0.07, 0.22, 0.25)
const SHEARLING := Color(0.92, 0.85, 0.7)
const SCARF := Color(1.0, 0.42, 0.12)
const SHIRT := Color(0.9, 0.88, 0.82)
const TEE := Color(0.19, 0.19, 0.24)
const TROUSERS := Color(0.2, 0.2, 0.25)
const POCKET := Color(0.16, 0.16, 0.2)
const BOOTS := Color(0.36, 0.17, 0.12)
const SOLE := Color(0.85, 0.8, 0.7)
const LEATHER := Color(0.42, 0.26, 0.15)
const GLOVE := Color(0.16, 0.13, 0.13)
const BRASS := Color(0.86, 0.63, 0.27)
const GUNMETAL := Color(0.24, 0.26, 0.3)
const VENT_GLOW := Color(1.0, 0.55, 0.2)
const EYE_WHITE := Color(0.97, 0.96, 0.93)
const PUPIL := Color(0.12, 0.08, 0.06)
const MOUTH := Color(0.22, 0.07, 0.08)

const MODEL := preload("res://models/raff.glb")
## How far in front of Raff the punch lands, in metres.
const PUNCH_REACH := 0.9
## The punch's timing, in seconds from the button: the wind-up ends and the
## strike starts, the fist lands, and the follow-through ends.
const PUNCH_STRIKE := 0.15
const PUNCH_LAND := 0.19
const PUNCH_HOLD := 0.36
## The step Raff lunges forward with as he strikes: speed (m/s) and time.
const LUNGE_SPEED := 6.0
const LUNGE_TIME := 0.08
## How long the slam hangs at the top before the drop, and how fast it drops.
const SLAM_HOLD := 0.14
const SLAM_SPEED := 24.0
## How far from where a slam lands it still knocks things, in metres.
const SLAM_REACH := 1.6
## How close Bud has to be for Raff to pick him up, in metres.
const LIFT_REACH := 2.3
## A throw: forward and upward speed (m/s). It takes Bud higher than his
## spring does (the mechanics test measures it), and his hover carries him
## further on the way down.
const THROW_SPEED := 7.5
const THROW_LIFT := 12.0
## Speed while carrying Bud, as a share of a run.
const CARRY_LOAD := 0.85
const FIDGETS: Array[String] = ["flex", "neck", "look"]
## Expressions: brow offset (y) and tilt for each brow, eye openness, mouth
## shape, and whether the eyes are crosses (knocked out).
const EXPRESSIONS := {
	"smirk": {"bl": Vector2(0.014, -0.08), "br": Vector2(-0.004, -0.2), "lid": 0.78, "mouth": "smirk"},
	"determined": {"bl": Vector2(-0.008, 0.26), "br": Vector2(-0.008, -0.26), "lid": 0.7, "mouth": "flat"},
	"grin": {"bl": Vector2(0.02, 0.0), "br": Vector2(0.02, 0.0), "lid": 0.82, "mouth": "grin"},
	"surprised": {"bl": Vector2(0.035, -0.12), "br": Vector2(0.035, 0.12), "lid": 1.15, "mouth": "open"},
	"effort": {"bl": Vector2(-0.016, 0.38), "br": Vector2(-0.016, -0.38), "lid": 0.5, "mouth": "grit"},
	"smug": {"bl": Vector2(0.03, -0.16), "br": Vector2(-0.01, -0.22), "lid": 0.5, "mouth": "smirk"},
	"ko": {"bl": Vector2(0.02, -0.2), "br": Vector2(0.02, 0.2), "lid": 1.0, "mouth": "wobble", "x": true},
}

var _rig: ModelRig
var _body: Node3D
var _torso: Node3D
var _head: Node3D
var _hip_l: Node3D
var _hip_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _sh_l: Node3D
var _sh_r: Node3D
var _el_l: Node3D
var _el_r: Node3D
var _fist: Node3D
var _knuckles: Node3D
var _brow_l: Node3D
var _brow_r: Node3D
var _brow_rest_y := 0.0
var _eyes: Array[Node3D] = []
var _eye_meshes: Array[Node3D] = []
var _xeyes: Array[Node3D] = []
var _mouths := {}
var _scarf: Array = []  # Array of Array[Node3D], one per tail, root first
var _stars: Node3D
var _vent_mat: StandardMaterial3D
var _weight: Node3D
var _clamp: Node3D
## Bud, while Raff holds him up.
var _carrying: PlayableCharacter

var _run_phase := 0.0
var _vent := 0.4
var _blink_timer := 2.0
var _blink_left := 0.0
var _look_timer := 2.0
var _look_yaw := 0.0
var _fidget := ""
var _fidget_time := 0.0
var _fidget_timer := 3.5
var _action_seen := ""
var _punch_landed := false
var _lunged := false
var _lunge_left := 0.0
var _last_knuckles := Vector3.ZERO


func _physics_process(delta: float) -> void:
	if _lunge_left > 0.0:
		_lunge_left -= delta
		var facing := get_facing_direction()
		var push := facing * maxf(LUNGE_SPEED, Vector3(velocity.x, 0.0, velocity.z).dot(facing))
		velocity.x = push.x
		velocity.z = push.z
	super(delta)
	if _carrying != null and (frozen or _carrying.carried_by != self):
		drop_partner()
	if player_controlled and not frozen and Input.is_action_just_pressed("ability"):
		use_ability()


## The ability button: throws Bud if he's held, slams in mid-air, lifts Bud
## when he's close and nothing punchable is, and otherwise punches.
func use_ability() -> void:
	if _carrying != null:
		throw_partner()
	elif can_slam() and not is_on_floor():
		slam()
	elif partner_in_reach() and not _punchable_in_reach():
		lift_partner()
	else:
		signature()


func signature() -> void:
	if action == "signature":
		return
	play_action("signature", 0.62)


func can_slam() -> bool:
	return has_part("slam")


func current_ability_label() -> String:
	if _carrying != null:
		return "THROW"
	if can_slam() and not is_on_floor():
		return "SLAM"
	if partner_in_reach() and not _punchable_in_reach():
		return "LIFT"
	return ability_label


func _on_parts_changed() -> void:
	if _weight:
		_weight.visible = can_slam()
	if _clamp:
		_clamp.visible = can_throw()
	if not can_throw():
		drop_partner()


# --- Lifting and throwing Bud ----------------------------------------------------

func can_throw() -> bool:
	return has_part("clamp")


func is_carrying() -> bool:
	return _carrying != null


## Whether Bud is close enough, and free, to be picked up.
func partner_in_reach() -> bool:
	if not can_throw() or _carrying != null or partner == null or not is_on_floor():
		return false
	if not partner.can_be_lifted():
		return false
	var to := partner.global_position - global_position
	return Vector2(to.x, to.z).length() <= LIFT_REACH and absf(to.y) < 0.7


## Over his head, in the clamp.
func carry_point() -> Vector3:
	return global_position + Vector3.UP * 1.95 + get_facing_direction() * 0.08


func lift_partner() -> void:
	if not partner_in_reach():
		return
	_carrying = partner
	partner.lift_by(self)
	max_air_jumps = 0
	load_factor = CARRY_LOAD
	play_action("lift", 0.3)
	Sfx.play("lift", 1.0, 0.0, 0.05)
	Sfx.play("bark", 1.0, -6.0, 0.08)


## Throws Bud the way Raff faces, from wherever he is, ground or air.
func throw_partner() -> void:
	if _carrying == null:
		return
	var thrown := _carrying
	_let_go()
	var facing := get_facing_direction()
	thrown.global_position = carry_point() + facing * 0.3
	thrown.launch(facing * THROW_SPEED + Vector3.UP * (THROW_LIFT + maxf(velocity.y, 0.0) * 0.5))
	play_action("throw", 0.42)
	Sfx.play("whoosh", 1.2, 0.0, 0.0)
	Fx.dust(self, global_position, 6, true)
	threw_partner.emit()


## Sets Bud down in front of Raff, as when swapping or being hit.
func drop_partner() -> void:
	if _carrying == null:
		return
	var held := _carrying
	_let_go()
	if held.carried_by != self:
		return
	var spot := global_position + get_facing_direction() * 0.7
	var query := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 1.0, spot + Vector3.DOWN * 1.5, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		held.set_down(global_position + Vector3.UP * 0.2)
	else:
		held.set_down((hit["position"] as Vector3) + Vector3.UP * 0.1)


func _let_go() -> void:
	_carrying = null
	max_air_jumps = 1
	load_factor = 1.0


func _before_hit() -> void:
	drop_partner()


func _respawn() -> void:
	drop_partner()
	super()


## Whether a punch thrown now would land on something.
func _punchable_in_reach() -> bool:
	var reach := global_position + get_facing_direction() * PUNCH_REACH + Vector3.UP * 0.8
	for n: Node in get_tree().get_nodes_in_group("punchable"):
		var target: Vector3 = n.call("punch_target")
		if target.distance_to(reach) <= float(n.get("punch_radius")):
			return true
	return false


## Hangs a moment at the top, then drops straight down; landing knocks
## whatever is close (see _on_dive_landed()).
func slam() -> void:
	if not can_slam() or dive_speed > 0.0 or is_on_floor():
		return
	air_hold = SLAM_HOLD
	dive_speed = SLAM_SPEED
	play_action("slam", 3.0)
	_sfx("whoosh")


## The slam lands. Anything in the "slammable" group within its slam_radius
## gets slammed(self), and anything punchable within SLAM_REACH gets
## punched(self). A slammable node has a `slam_radius` property and
## `slam_target()` and `slammed(by)` methods; CrackedBoards and SlamPlate are
## the two so far.
func _on_dive_landed() -> void:
	play_action("slam_land", 0.5)
	var at := global_position
	Fx.ring_pop(self, at + Vector3.UP * 0.05, VENT_GLOW, SLAM_REACH * 2.0)
	Fx.dust(self, at, 18, true)
	Fx.sparkle(self, at + Vector3.UP * 0.2, VENT_GLOW, 14)
	Sfx.play("smash", 0.7, 0.0, 0.0)
	Sfx.play("punch", 0.75, 0.0, 0.0)
	var hits := 0
	for n: Node in get_tree().get_nodes_in_group("slammable"):
		var target: Vector3 = n.call("slam_target")
		if target.distance_to(at) <= float(n.get("slam_radius")):
			n.call("slammed", self)
			hits += 1
	for n: Node in get_tree().get_nodes_in_group("punchable"):
		var target: Vector3 = n.call("punch_target")
		if target.distance_to(at + Vector3.UP * 0.5) <= SLAM_REACH:
			n.call("punched", self)
			hits += 1
	if player_controlled:
		CameraRig.shake_view(self, 0.8)
	if hits > 0:
		Fx.hit_stop(self, 0.06)


## Calls punched(self) on every node in the "punchable" group whose strike
## point is within reach of the gauntlet, and returns how many it hit. A
## punchable node has a `punch_radius` property and `punch_target()` and
## `punched(by)` methods; ScrapCrate, HighStriker and Windup so far.
func _hit_punchables() -> int:
	var reach := global_position + get_facing_direction() * PUNCH_REACH + Vector3.UP * 0.8
	var hits := 0
	for n: Node in get_tree().get_nodes_in_group("punchable"):
		var target: Vector3 = n.call("punch_target")
		if target.distance_to(reach) <= float(n.get("punch_radius")):
			n.call("punched", self)
			hits += 1
	return hits


## Steps into the punch, unless Raff is in the air or the step would take
## him off an edge.
func _start_lunge() -> void:
	if not is_on_floor():
		return
	var ahead := global_position + get_facing_direction() * (LUNGE_SPEED * LUNGE_TIME + 0.35) + Vector3.UP * 0.3
	var query := PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 1.0, 1)
	if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return
	_lunge_left = LUNGE_TIME


## The fist lands. A hit stops the lunge dead, freezes the moment and shakes
## the view; a swing at nothing still flashes and kicks up dust.
func _land_punch() -> void:
	var at := _knuckles.global_position
	var facing := get_facing_direction()
	var hits := _hit_punchables()
	Fx.dust(self, global_position + facing * 0.3, 8, true)
	if hits > 0:
		_lunge_left = 0.0
		velocity.x = 0.0
		velocity.z = 0.0
		Fx.impact(self, at, facing, VENT_GLOW, 1.25)
		Fx.sparkle(self, at, VENT_GLOW, 14)
		Fx.hit_stop(self, 0.07)
		Sfx.play("punch", 1.0, 0.0)
		if player_controlled:
			CameraRig.shake_view(self, 0.6)
	else:
		Fx.impact(self, at, facing, VENT_GLOW, 0.75, false)
		Sfx.play("punch", 1.35, -9.0)
		if player_controlled:
			CameraRig.shake_view(self, 0.25)


# --- Build ---------------------------------------------------------------------

func _build_visual(root: Node3D) -> void:
	_vent_mat = Toon.glow(VENT_GLOW)
	var m := {
		"skin": Toon.cloth(SKIN, 0.06),
		"plaster": Toon.cloth(PLASTER, 0.02),
		"hair": Toon.cloth(HAIR, 0.06),
		"jacket": Toon.cloth(JACKET, 0.04),
		"jacket_dark": Toon.cloth(JACKET_DARK, 0.03),
		"shearling": Toon.cloth(SHEARLING, 0.0),
		"scarf": Toon.cloth(SCARF, 0.03),
		"tee": Toon.cloth(TEE, 0.03),
		"trousers": Toon.cloth(TROUSERS, 0.03),
		"pocket": Toon.cloth(POCKET, 0.02),
		"boots": Toon.cloth(BOOTS, 0.2),
		"sole": Toon.cloth(SOLE, 0.02),
		"leather": Toon.cloth(LEATHER, 0.12),
		"glove": Toon.cloth(GLOVE, 0.1),
		"gauge": Toon.cloth(SHIRT, 0.1),
		"brass": Toon.metal(BRASS),
		"gunmetal": Toon.metal(GUNMETAL, 0.7),
		"eye_white": Toon.cloth(EYE_WHITE, 0.3),
		"pupil": Toon.cloth(PUPIL, 0.6),
		"mouth": Toon.cloth(MOUTH, 0.0),
		"vent": _vent_mat,
		"glint": Toon.glow(Color.WHITE),
	}
	# The model and its skeleton come from tools/blender/raff.py; the rig
	# gives a pivot per bone for the animation below to move.
	_rig = ModelRig.new()
	_rig.build(root, MODEL, m)
	_body = _rig.joint("body")
	_torso = _rig.joint("torso")
	_head = _rig.joint("head")
	_hip_l = _rig.joint("hip_l")
	_hip_r = _rig.joint("hip_r")
	_knee_l = _rig.joint("knee_l")
	_knee_r = _rig.joint("knee_r")
	_sh_l = _rig.joint("sh_l")
	_sh_r = _rig.joint("sh_r")
	_el_l = _rig.joint("el_l")
	_el_r = _rig.joint("el_r")
	_fist = _rig.joint("fist")
	_knuckles = _rig.joint("knuckles")
	_brow_l = _rig.joint("brow_l")
	_brow_r = _rig.joint("brow_r")
	_brow_rest_y = _brow_l.position.y
	_eyes.clear()
	_eye_meshes.clear()
	_xeyes.clear()
	for side in ["l", "r"]:
		_eyes.append(_rig.joint("eye_" + side))
		_eye_meshes.append(_rig.mesh("eye_%s_mesh" % side))
		_xeyes.append(_rig.mesh("xeye_%s_mesh" % side))
	_mouths.clear()
	for key: String in ["smirk", "grin", "open", "grit", "flat", "wobble"]:
		_mouths[key] = _rig.mesh("mouth_%s_mesh" % key)
	_scarf.clear()
	for n in 2:
		var tail: Array[Node3D] = []
		while _rig.has_joint("scarf%d_%d" % [n, tail.size()]):
			tail.append(_rig.joint("scarf%d_%d" % [n, tail.size()]))
		_scarf.append(tail)
	# The face pieces sit just off the skin, so they don't cast shadows.
	for node: MeshInstance3D in _eye_meshes + _xeyes + _mouths.values() + [_rig.mesh("face_mesh")]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# The high striker's weight, bolted along the back of the gauntlet once he
	# has it. The gauge is on the front and the pistons run down the outside.
	_weight = _pivot(_el_r, Vector3(0, -0.13, -0.165))
	_part(_weight, Toon.cylinder(0.062, 0.062, 0.15), Toon.metal(GUNMETAL.darkened(0.25), 0.6), Vector3.ZERO)
	_part(_weight, Toon.cylinder(0.064, 0.064, 0.045), Toon.cloth(Color(0.72, 0.18, 0.17), 0.1), Vector3.ZERO)
	for y: float in [-0.07, 0.07]:
		_part(_weight, Toon.cylinder(0.066, 0.066, 0.016), m["brass"], Vector3(0, y, 0))
	_weight.visible = can_slam()

	# The gondola clamp: two brass jaws either side of the fist, for holding
	# Bud up by his lunchbox.
	_clamp = _pivot(_fist, _rig.joint("knuckles").position.lerp(Vector3.ZERO, 0.35))
	var jaw := Toon.metal(BRASS)
	var bolt := Toon.metal(GUNMETAL.darkened(0.2), 0.6)
	for side: float in [-1.0, 1.0]:
		_part(_clamp, Toon.rounded_box(Vector3(0.03, 0.17, 0.06), 0.012, 2), jaw, Vector3(0.0, -0.06, side * 0.125))
		_part(_clamp, Toon.rounded_box(Vector3(0.05, 0.03, 0.07), 0.01, 2), jaw, Vector3(0.0, -0.15, side * 0.105))
		_part(_clamp, Toon.cylinder(0.022, 0.022, 0.03), bolt, Vector3(0.0, 0.01, side * 0.125), Vector3(PI / 2, 0, 0))
	_clamp.visible = can_throw()

	# Stars that circle his head when he's knocked out.
	_stars = _pivot(_head, Vector3(0, 0.5, 0))
	for i in 3:
		var a := TAU * i / 3.0
		var star := _part(_stars, Toon.star(0.035, 0.015, 0.014), Toon.glow(Color(1.0, 0.85, 0.35)), Vector3(cos(a) * 0.2, 0, sin(a) * 0.2))
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.visible = false


# --- Animate -------------------------------------------------------------------

func _animate(delta: float, horizontal_speed: float) -> void:
	var t := clampf(horizontal_speed / move_speed, 0.0, 1.0)
	var grounded := is_on_floor()
	var k := 1.0 - exp(-14.0 * delta)
	if action != _action_seen:
		_action_seen = action
		_punch_landed = false
		_lunged = false
		if action == "ko":
			Sfx.play("land", 0.8)
			Fx.dust(self, global_position, 10, true)

	# Pose targets; each state below overrides what it needs.
	var body_y := sin(anim_time * 2.2) * 0.006
	var body_z := 0.0
	var lean := 0.0
	var tilt := 0.0
	var twist := 0.0
	var hip_l := Vector3.ZERO
	var hip_r := Vector3.ZERO
	var knee_l := Vector3.ZERO
	var knee_r := Vector3.ZERO
	var sh_l := Vector3(0.1, 0, 0.12)
	var sh_r := Vector3(0.05, 0, -0.14)
	var el_l := Vector3(-0.2, 0, 0)
	var el_r := Vector3(-0.15, 0, 0)
	var head := Vector3.ZERO
	var fist := 1.0
	var vent := 0.4
	var scarf_lift := 0.3
	var expr := "smirk"

	_update_fidget(delta, grounded and t < 0.1 and action == "" and not hold_still)
	if action == "signature":
		k = 1.0 - exp(-26.0 * delta)
		var a := action_time
		expr = "effort"
		if a < PUNCH_STRIKE:
			# Wind up: crouch, coil the shoulders right round, gauntlet drawn
			# back past the hip, the free hand out in front as a guard.
			var w := a / PUNCH_STRIKE
			twist = 0.95 * w
			lean = -0.12 * w
			body_y = -0.1 * w
			hip_l = Vector3(-0.5, 0, 0.16)
			knee_l = Vector3(0.5, 0, 0)
			hip_r = Vector3(0.3, 0, -0.16)
			knee_r = Vector3(0.6, 0, 0)
			sh_r = Vector3(0.95 * w, 0, -0.45)
			el_r = Vector3(-2.2 * w, 0, 0)
			sh_l = Vector3(-1.0 * w, 0, 0.35)
			el_l = Vector3(-1.5, 0, 0)
			fist = 1.0 + 0.1 * w
			vent = 0.4 + 1.8 * w
		elif a < PUNCH_HOLD:
			# Strike and follow-through: the body uncoils behind the fist,
			# front knee bent, back leg driving, gauntlet at full stretch.
			k = 1.0 - exp(-48.0 * delta)
			twist = -0.75
			lean = 0.38
			body_y = -0.1
			body_z = 0.22 if a < PUNCH_LAND + 0.06 else 0.16
			hip_l = Vector3(-0.8, 0, 0.14)
			knee_l = Vector3(0.65, 0, 0)
			hip_r = Vector3(0.65, 0, -0.14)
			knee_r = Vector3(0.12, 0, 0)
			sh_r = Vector3(-1.66, 0, -0.02)
			el_r = Vector3(-0.02, 0, 0)
			sh_l = Vector3(0.9, 0, 0.55)
			el_l = Vector3(-1.5, 0, 0)
			fist = 1.25 if a < PUNCH_LAND + 0.08 else 1.1
			vent = 3.5
			scarf_lift = 0.9
			if not _lunged:
				_lunged = true
				_start_lunge()
				Sfx.play("swing", 1.0, -2.0)
			if not _punch_landed:
				Fx.smear(self, _last_knuckles, _knuckles.global_position, VENT_GLOW.lightened(0.35), 0.13)
				if a >= PUNCH_LAND:
					_punch_landed = true
					_land_punch()
		else:
			expr = "smirk"
			vent = 1.2
	elif action == "slam":
		k = 1.0 - exp(-22.0 * delta)
		expr = "effort"
		vent = 2.5
		scarf_lift = 1.0
		if air_hold > 0.0:
			# Tucked at the top, gauntlet raised.
			hip_l = Vector3(-1.3, 0, 0.1)
			knee_l = Vector3(1.8, 0, 0)
			hip_r = Vector3(-1.1, 0, -0.1)
			knee_r = Vector3(1.6, 0, 0)
			sh_r = Vector3(-2.9, 0, -0.25)
			el_r = Vector3(-0.9, 0, 0)
			sh_l = Vector3(-0.6, 0, 0.9)
			lean = -0.1
		else:
			# Dropping, gauntlet first.
			hip_l = Vector3(-0.9, 0, 0.1)
			knee_l = Vector3(1.2, 0, 0)
			hip_r = Vector3(-0.6, 0, -0.1)
			knee_r = Vector3(1.0, 0, 0)
			sh_r = Vector3(-0.35, 0, -0.05)
			el_r = Vector3(0, 0, 0)
			sh_l = Vector3(-0.2, 0, 1.3)
			lean = 0.3
	elif action == "slam_land":
		# Down on one knee, gauntlet planted.
		expr = "smug" if action_time > 0.25 else "effort"
		vent = 2.0
		body_y = -0.3
		lean = 0.45
		hip_l = Vector3(-1.2, 0, 0.12)
		knee_l = Vector3(1.4, 0, 0)
		hip_r = Vector3(0.2, 0, -0.12)
		knee_r = Vector3(1.6, 0, 0)
		sh_r = Vector3(-0.55, 0, -0.1)
		el_r = Vector3(-0.1, 0, 0)
		sh_l = Vector3(0.3, 0, 0.6)
		el_l = Vector3(-0.8, 0, 0)
	elif action == "victory":
		var a := action_time
		expr = "grin"
		vent = 1.5
		if a < 0.22:
			body_y = -0.08
			knee_l = Vector3(0.5, 0, 0)
			knee_r = Vector3(0.5, 0, 0)
			hip_l = Vector3(-0.3, 0, 0.05)
			hip_r = Vector3(-0.3, 0, -0.05)
		elif a < 1.45:
			var h := clampf((a - 0.22) / 0.3, 0.0, 1.0)
			body_y = sin(h * PI) * 0.18
			if h < 1.0:
				hip_l = Vector3(-0.9, 0, 0.1)
				knee_l = Vector3(1.4, 0, 0)
				hip_r = Vector3(-0.2, 0, -0.1)
				knee_r = Vector3(0.6, 0, 0)
			# Gauntlet punched skyward, two-finger salute off the brow.
			sh_r = Vector3(-2.95, 0, -0.12)
			el_r = Vector3(-0.15, 0, 0)
			if a < 1.0:
				sh_l = Vector3(-2.45, 0, 0.55)
				el_l = Vector3(-2.35, 0, 0)
			else:
				sh_l = Vector3(-1.9, 0, 1.25)
				el_l = Vector3(-0.6, 0, 0)
				expr = "smug"
			head = Vector3(-0.12, 0, 0.08)
			if not _punch_landed and a >= 0.45:
				_punch_landed = true
				Fx.sparkle(self, _fist.global_position, VENT_GLOW, 16)
				Sfx.play("cheer", 0.9)
		else:
			expr = "smug"
	elif action == "throw":
		# Both arms swung through and over, leaning into it.
		k = 1.0 - exp(-30.0 * delta)
		expr = "effort" if action_time < 0.2 else "grin"
		lean = 0.35
		body_y = -0.06
		sh_r = Vector3(-1.2, 0, -0.2)
		el_r = Vector3(-0.1, 0, 0)
		sh_l = Vector3(-1.3, 0, 0.2)
		el_l = Vector3(-0.1, 0, 0)
		hip_l = Vector3(-0.6, 0, 0.12)
		knee_l = Vector3(0.5, 0, 0)
		hip_r = Vector3(0.5, 0, -0.12)
		knee_r = Vector3(0.2, 0, 0)
		vent = 2.5
		scarf_lift = 0.9
	elif action == "hurt":
		# Thrown back by a hit: arms flung out, leaning away.
		lean = -0.5
		sh_l = Vector3(-1.5, 0, 0.7)
		sh_r = Vector3(-1.2, 0, -0.7)
		hip_l = Vector3(0.4, 0, 0.1)
		hip_r = Vector3(-0.3, 0, -0.1)
		expr = "surprised"
	elif action == "ko":
		var a := action_time
		if a < 0.25:
			# Knocked back.
			lean = -0.55
			sh_l = Vector3(-1.6, 0, 0.6)
			sh_r = Vector3(-1.3, 0, -0.6)
			expr = "surprised"
		elif a < 1.85:
			# Sat on the floor, propped on his arms, seeing stars.
			body_y = -0.42
			lean = -0.18
			hip_l = Vector3(-1.45, 0, 0.25)
			hip_r = Vector3(-1.35, 0, -0.25)
			knee_l = Vector3(0.35, 0, 0)
			knee_r = Vector3(0.6, 0, 0)
			sh_l = Vector3(0.65, 0, 0.45)
			sh_r = Vector3(0.55, 0, -0.55)
			el_l = Vector3(0.1, 0, 0)
			el_r = Vector3(0.1, 0, 0)
			head = Vector3(cos(anim_time * 6.0) * 0.1, 0, sin(anim_time * 6.0) * 0.2)
			expr = "ko"
			vent = 0.1
		else:
			expr = "determined"
	elif not grounded:
		scarf_lift = 0.7
		if velocity.y > 0.0:
			hip_l = Vector3(-1.0, 0, 0.05)
			knee_l = Vector3(1.5, 0, 0)
			hip_r = Vector3(-0.2, 0, -0.05)
			knee_r = Vector3(0.4, 0, 0)
			sh_r = Vector3(-2.8, 0, -0.25)
			el_r = Vector3(-0.3, 0, 0)
			sh_l = Vector3(0.5, 0, 0.9)
			el_l = Vector3(-0.6, 0, 0)
			lean = 0.1
			expr = "grin"
		else:
			hip_l = Vector3(-0.4, 0, 0.15)
			knee_l = Vector3(0.5, 0, 0)
			hip_r = Vector3(0.3, 0, -0.15)
			knee_r = Vector3(0.7, 0, 0)
			sh_l = Vector3(-0.2, 0, 1.5)
			sh_r = Vector3(-0.2, 0, -1.2)
			el_l = Vector3(-0.3, 0, 0)
			el_r = Vector3(-0.3, 0, 0)
			expr = "surprised" if velocity.y < -7.0 else "determined"
	elif t > 0.1:
		# Run: lean in, heavy gauntlet swing, scarf streaming.
		_run_phase += delta * (5.0 + 7.0 * t)
		var s := sin(_run_phase)
		lean = 0.24 * t
		body_y = absf(cos(_run_phase)) * 0.06 * t - 0.02 * t
		twist = s * 0.14 * t
		hip_l = Vector3(s * 0.9 * t, 0, 0.03)
		hip_r = Vector3(-s * 0.9 * t, 0, -0.03)
		knee_l = Vector3((0.25 + 1.15 * maxf(s, 0.0)) * t, 0, 0)
		knee_r = Vector3((0.25 + 1.15 * maxf(-s, 0.0)) * t, 0, 0)
		sh_l = Vector3(-s * 0.85 * t, 0, 0.15)
		el_l = Vector3(-1.3 * t, 0, 0)
		sh_r = Vector3(s * 0.55 * t, 0, -0.28)
		el_r = Vector3(-0.8 * t, 0, 0)
		head = Vector3(-lean * 0.6, -twist * 0.6, 0)
		scarf_lift = maxf(t, 0.3)
		expr = "determined" if t > 0.6 else "smirk"
	else:
		# Idle: weight on one leg, hand on hip, gauntlet hanging heavy.
		tilt = 0.04
		hip_l = Vector3(-0.04, 0, 0.07)
		hip_r = Vector3(0.12, 0, -0.03)
		knee_r = Vector3(0.24, 0, 0)
		sh_l = Vector3(0.25, 0, 0.8)
		el_l = Vector3(0, 0, -1.95)
		sh_r = Vector3(-0.04, 0, -0.15)
		el_r = Vector3(-0.15, 0, 0)
		_look_timer -= delta
		if hold_still:
			_look_yaw = 0.0
		elif _look_timer <= 0.0:
			_look_timer = randf_range(1.5, 3.5)
			_look_yaw = randf_range(-0.5, 0.5) if randf() < 0.6 else 0.0
		head = Vector3(0.04, _look_yaw, -0.05)
		match _fidget:
			"flex":
				# Raises the gauntlet, clenches it, admires it.
				sh_r = Vector3(-1.25, 0, -0.25)
				el_r = Vector3(-1.65, 0, 0)
				fist = 1.0 + (0.12 if fmod(_fidget_time, 0.45) < 0.12 and _fidget_time > 0.4 else 0.0)
				vent = 1.4 if _fidget_time > 0.4 else 0.6
				head = Vector3(0.25, -0.35, 0.05)
				expr = "smug"
				if _fidget_time - delta < 0.5 and _fidget_time >= 0.5:
					Fx.dust(self, _fist.global_position, 4)
			"neck":
				var n := _fidget_time / 1.0
				head = Vector3(0.05, 0, sin(n * TAU) * 0.3)
				expr = "flat"
			"look":
				head = Vector3(-0.1, 0.7, 0)
				expr = "determined"

	if _carrying != null and action != "throw":
		# Holding Bud up overhead in both hands, gauntlet underneath.
		sh_r = Vector3(-2.75, 0, -0.32)
		el_r = Vector3(-0.55, 0, 0)
		sh_l = Vector3(-2.75, 0, 0.32)
		el_l = Vector3(-0.55, 0, 0)
		head = Vector3(-0.15, head.y, head.z)
		if action == "lift":
			expr = "effort"
			body_y = -0.12
		elif action == "":
			expr = "grin" if t < 0.1 else "determined"

	# Apply.
	_last_knuckles = _knuckles.global_position
	var kh := 1.0 - exp(-8.0 * delta)
	_body.position.y = lerpf(_body.position.y, body_y, k)
	_body.position.z = lerpf(_body.position.z, body_z, k)
	_drive(_torso, Vector3(lean, twist, tilt), k)
	_drive(_hip_l, hip_l, k)
	_drive(_hip_r, hip_r, k)
	_drive(_knee_l, knee_l, k)
	_drive(_knee_r, knee_r, k)
	_drive(_sh_l, sh_l, k)
	_drive(_sh_r, sh_r, k)
	_drive(_el_l, el_l, k)
	_drive(_el_r, el_r, k)
	_drive(_head, head, kh)
	_fist.scale = _fist.scale.lerp(Vector3.ONE * fist, k)
	_vent = lerpf(_vent, vent, k)
	_vent_mat.albedo_color = Color(VENT_GLOW * (0.35 + _vent), 1.0)
	_animate_scarf(delta, scarf_lift)
	_stars.visible = expr == "ko" and expression_override == ""
	_stars.rotation.y += delta * 5.0
	_apply_expression(expression_override if expression_override != "" else expr, delta)


func _animate_scarf(delta: float, lift: float) -> void:
	var k := 1.0 - exp(-10.0 * delta)
	for n in _scarf.size():
		var tail: Array = _scarf[n]
		for i in tail.size():
			var seg: Node3D = tail[i]
			var hang := -1.25 if i == 0 else -0.05
			var stream := 0.12 if i == 0 else 0.02
			var wave := sin(anim_time * (3.0 + 9.0 * lift) - i * 0.9 + n * 1.3) * (0.06 + 0.2 * lift)
			var sway := sin(anim_time * 1.7 - i * 0.6 + n * 2.0) * 0.12 * (0.4 + lift)
			# Twist along the length so the cloth turns its face to the camera.
			var twist := sin(anim_time * (1.6 + 3.0 * lift) - i * 0.8 + n * 1.7) * 0.3 * (0.3 + lift)
			var target := Vector3(lerpf(hang, stream, lift) + wave * (0.4 if i == 0 else 1.0), sway, twist)
			seg.rotation = seg.rotation.lerp(target, k)


func _apply_expression(expr_name: String, delta: float) -> void:
	var e: Dictionary = EXPRESSIONS.get(expr_name, EXPRESSIONS["smirk"])
	var k := 1.0 - exp(-18.0 * delta)
	var bl: Vector2 = e["bl"]
	var br: Vector2 = e["br"]
	_brow_l.position.y = lerpf(_brow_l.position.y, _brow_rest_y + bl.x, k)
	_brow_l.rotation.z = lerpf(_brow_l.rotation.z, bl.y, k)
	_brow_r.position.y = lerpf(_brow_r.position.y, _brow_rest_y + br.x, k)
	_brow_r.rotation.z = lerpf(_brow_r.rotation.z, br.y, k)

	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(2.0, 4.5)
		_blink_left = 0.12
	_blink_left = maxf(_blink_left - delta, 0.0)
	var crosses: bool = e.get("x", false)
	var lid: float = e["lid"]
	if _blink_left > 0.0 and not crosses and expression_override == "":
		lid = 0.08
	for eye in _eyes:
		eye.scale.y = lerpf(eye.scale.y, lid, 1.0 - exp(-40.0 * delta))
	for eye in _eye_meshes:
		eye.visible = not crosses
	for cross in _xeyes:
		cross.visible = crosses
	var mouth: String = e["mouth"]
	for key: String in _mouths:
		(_mouths[key] as Node3D).visible = key == mouth


func _update_fidget(delta: float, can_fidget: bool) -> void:
	if _fidget != "":
		_fidget_time += delta
		var length := 1.4 if _fidget == "flex" else (1.0 if _fidget == "neck" else 1.6)
		if _fidget_time >= length or not can_fidget:
			_fidget = ""
		return
	if not can_fidget:
		_fidget_timer = maxf(_fidget_timer, 2.0)
		return
	_fidget_timer -= delta
	if _fidget_timer <= 0.0:
		_fidget_timer = randf_range(3.5, 6.5)
		start_fidget(FIDGETS.pick_random())


## Starts an idle fidget by name ("flex", "neck" or "look").
func start_fidget(fidget_name: String) -> void:
	_fidget = fidget_name
	_fidget_time = 0.0
