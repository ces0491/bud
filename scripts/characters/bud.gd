class_name Bud
extends PlayableCharacter
## Bud: a stray robot dog who ran away from the Stormfair, where he was the
## "Amazing Mechanical Mutt". Patched together from carnival scrap: a lunchbox
## body, an old TV for a head, a radar-dish ear, a spring for one back leg and
## a frayed cable for a tail. Small and quick, he fits through tiny gaps and
## scans for hidden gears. The Barker kept some of his parts (see Parts):
## with his soup-can jets back he hovers while Jump is held, with his tail
## plug back he can plug into a socket to power whatever it runs, and with his
## spring back, holding the ability button winds it for a high jump. Until
## then a length of pipe stands in for the spring. With his screen lamp back,
## his screen lights dark places and throws a beam that bounces off mirrors
## (see LampBeam and DarkArea). With his speaker back, his scan comes with a
## bark that breaks glass and rings bells from a distance. With his magnet
## back, holding the ability button near iron on a rail pulls it to him.

const PAINT := Color(0.72, 0.2, 0.17)
const CREAM := Color(0.93, 0.86, 0.7)
const PLASTIC := Color(0.84, 0.79, 0.66)
const BEZEL := Color(0.14, 0.14, 0.17)
const IRON := Color(0.3, 0.32, 0.37)
const CHROME := Color(0.78, 0.8, 0.86)
const RUBBER := Color(0.11, 0.11, 0.13)
const RUST := Color(0.48, 0.27, 0.15)
const BRASS := Color(0.86, 0.63, 0.27)
const SCREEN_GLOW := Color(0.35, 0.95, 1.0)
## The face screen inside the TV's bezel. tools/blender/bud.py reads this to
## size the bezel, so rebuild the model after changing it.
const SCREEN_SIZE := Vector2(0.24, 0.18)
const MODEL := preload("res://models/bud.glb")

const SCAN_RADIUS := 8.0
const AUTO_SCAN_RADIUS := 3.5
## How far from a socket's plug point Bud can be and still plug in.
const PLUG_REACH := 1.6
const FIDGETS: Array[String] = ["scratch", "chase", "glitch"]
## Holding the ability button longer than this winds the spring instead of
## scanning.
const WIND_TAP := 0.16
## Seconds of winding past WIND_TAP for a full-height spring jump.
const WIND_FULL := 0.55
## Spring jump speeds with the least and the most winding. With gravity at 24
## they rise about 1.7 m and 3.8 m; Raff's jump and air jump reach about 2.9 m.
const SPRING_MIN := 9.0
const SPRING_MAX := 13.5
## How far a bark carries, from his screen, in metres.
const BARK_RANGE := 11.0
## How far off, and how far either side of where he faces, iron can be for
## the magnet to take hold of it.
const MAGNET_REACH := 10.0
const MAGNET_CONE := deg_to_rad(50.0)
## How far round him the lamp lights the dark, and round where its beam ends.
const LAMP_RADIUS := 6.5
const BEAM_END_RADIUS := 2.4

var _rig: ModelRig
var _body: Node3D
var _head: Node3D
var _head_look: Node3D
var _screen: BudScreen
var _dish: Node3D
var _dish_axis := Vector3.UP
var _dish_angle := 0.0
var _flap: Node3D
## Front-left, front-right, back-left (the spring), back-right.
var _legs: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _plug: Node3D
var _jets: Array[Node3D] = []  # joints at the nozzles, scaled to flicker
var _flames: Array[MeshInstance3D] = []
var _trail: CPUParticles3D
## Hip height, used as the pivot when Bud sits, rears up or topples over.
var _hip_y := 0.33

var _trot := 0.0
var _pitch := 0.0
var _roll := 0.0
var _lift := 0.0
var _turn := 0.0
var _pivot_z := 0.0
var _blink_timer := 1.5
var _blink_left := 0.0
var _happy_left := 0.0
var _idle_time := 0.0
var _look_timer := 1.0
var _look_target := Vector2.ZERO  # x = yaw, y = tilt
var _fidget := ""
var _fidget_time := 0.0
var _fidget_timer := 4.0
var _spark_timer := 0.0
var _action_seen := ""
var _scan_cooldown := 0.0
var _auto_scan_timer := 0.0
var _cans_mesh: MeshInstance3D
var _tail_mesh: MeshInstance3D
var _spring_mesh: MeshInstance3D
var _peg_mesh: MeshInstance3D
var _winding := false
var _wind := 0.0
var _wind_click := 0.0
## Where the plug sits at rest, in the visual's space (forward is +Z).
var _plug_rest := Vector3.ZERO
var _socket: PowerSocket
var _broadcast_left := 0.0
var _hood: Node3D
var _speaker: Node3D
var _magnet: Node3D
var _beam: LampBeam
var _lamp_light: OmniLight3D
var _lamp_on := false
## The iron his magnet holds while the ability button is down.
var _pulling: Node3D
var _pull_time := 0.0
var _pull_fx := 0.0


func _physics_process(delta: float) -> void:
	# Plugged in, Bud stays put until the player walks or jumps him away.
	if _socket != null and player_controlled and not frozen and not puppet:
		if _get_player_move().length() > 0.3 or Input.is_action_just_pressed("jump"):
			unplug()
	super(delta)
	_scan_cooldown = maxf(_scan_cooldown - delta, 0.0)
	_broadcast_left = maxf(_broadcast_left - delta, 0.0)
	_update_lamp()
	if frozen or puppet:
		return
	if player_controlled:
		if Input.is_action_just_pressed("ability"):
			use_ability()
		_update_wind(delta)
		_update_pull(delta)
	else:
		_winding = false
		_stop_pull()
		# Following along, Bud's dish picks up hidden gears by itself.
		_auto_scan_timer -= delta
		if _auto_scan_timer <= 0.0:
			_auto_scan_timer = 0.4
			for gear: Node3D in get_tree().get_nodes_in_group("hidden_gears"):
				if global_position.distance_to(gear.global_position) <= AUTO_SCAN_RADIUS:
					gear.call("reveal")
					emote_happy(1.5)
					Sfx.play("bark", 1.0, 0.0, 0.08)
					get_tree().call_group("hud", "show_hint", "Bud picked up a hidden gear.", 2.5)


func signature() -> void:
	scan()


## The ability button: unplugs if he's plugged in, plugs into a socket in
## reach, takes hold of iron in reach with his magnet, starts winding the
## spring if he has it and is standing, and otherwise scans. Let go quickly,
## the magnet or the spring scans instead (see _update_pull() and
## _update_wind()).
func use_ability() -> void:
	if carried_by != null:
		return
	if _socket != null:
		unplug()
		return
	var socket := socket_in_reach()
	var iron := magnet_in_reach()
	if socket != null:
		plug_into(socket)
	elif iron != null:
		_pulling = iron
		_pull_time = 0.0
		_pull_fx = 0.0
	elif can_spring() and is_on_floor():
		_winding = true
		_wind = 0.0
		_wind_click = 0.0
	else:
		scan()


func current_ability_label() -> String:
	if _socket != null:
		return "UNPLUG"
	if socket_in_reach() != null:
		return "PLUG"
	if _winding and _wind >= WIND_TAP:
		return "SPRING"
	if _pulling != null or magnet_in_reach() != null:
		return "PULL"
	if has_part("speaker"):
		return "BARK"
	return ability_label


func can_be_lifted() -> bool:
	return super() and _socket == null and not _winding and _pulling == null


func can_spring() -> bool:
	return has_part("spring")


## How far the spring is wound, from 0 to 1, or -1 when it isn't being wound.
func wind_amount() -> float:
	if not _winding or _wind < WIND_TAP:
		return -1.0
	return clampf((_wind - WIND_TAP) / WIND_FULL, 0.0, 1.0)


## Launches him off the spring: `charge` 0 is the smallest spring jump and 1
## the highest. A full charge turns him over on the way up.
func spring_jump(charge: float) -> void:
	if not can_spring():
		return
	charge = clampf(charge, 0.0, 1.0)
	_winding = false
	bounce(lerpf(SPRING_MIN, SPRING_MAX, charge))
	if charge < 1.0:
		_spin = 0.0
	Sfx.play("boing", lerpf(0.75, 1.15, charge), 0.0, 0.0)
	Fx.dust(self, global_position, 8 + int(charge * 10.0), true)


## Winding while the button is held; letting go jumps, or scans if it was
## only a tap. Leaving the ground or being plugged in drops the wind.
func _update_wind(delta: float) -> void:
	if not _winding:
		return
	if not is_on_floor() or anchored or not can_spring():
		_winding = false
		return
	_wind += delta
	if Input.is_action_pressed("ability"):
		var w := wind_amount()
		if w >= 0.0:
			_wind_click -= delta
			if _wind_click <= 0.0 and w < 1.0:
				_wind_click = 0.09
				Sfx.play("click", 0.8 + w * 0.8, -6.0, 0.0)
		return
	var charge := wind_amount()
	_winding = false
	if charge < 0.0:
		scan()
	else:
		spring_jump(charge)


## Creeps while winding or pulling, so he can still turn to aim.
func _get_player_move() -> Vector3:
	var move := super()
	return move * 0.2 if _winding or _pulling != null else move


# --- Magnet --------------------------------------------------------------------

## The nearest iron his magnet can take hold of, roughly ahead of him: a node
## in the "magnetic" group, with magnet_point() and pull_toward(pos, delta).
func magnet_in_reach() -> Node3D:
	if not has_part("magnet") or carried_by != null:
		return null
	var facing := get_facing_direction()
	var ahead := Vector2(facing.x, facing.z)
	var best: Node3D = null
	var best_dist := MAGNET_REACH
	for node in get_tree().get_nodes_in_group("magnetic"):
		var iron := node as Node3D
		var to: Vector3 = (iron.call("magnet_point") as Vector3) - global_position
		if absf(to.y) > 3.5:
			continue
		var flat := Vector2(to.x, to.z)
		var dist := flat.length()
		if dist > best_dist:
			continue
		if dist > 1.2 and absf(ahead.angle_to(flat)) > MAGNET_CONE:
			continue
		best = iron
		best_dist = dist
	return best


func is_pulling() -> bool:
	return _pulling != null and _pull_time >= WIND_TAP


## Pulls while the button is held; a quick tap scans instead.
func _update_pull(delta: float) -> void:
	if _pulling == null:
		return
	if not is_instance_valid(_pulling) or anchored or not has_part("magnet") or not is_on_floor():
		_stop_pull()
		return
	_pull_time += delta
	if Input.is_action_pressed("ability"):
		if _pull_time < WIND_TAP:
			return
		var at: Vector3 = _pulling.call("magnet_point")
		var to := at - global_position
		set_facing(atan2(to.x, to.z))
		_pulling.call("pull_toward", global_position, delta)
		_pull_fx -= delta
		if _pull_fx <= 0.0:
			_pull_fx = 0.12
			var from := _magnet.global_position
			for i in 4:
				var f := randf()
				Fx.sparkle(self, from.lerp(at, f), Palette.NEON_PINK if i % 2 == 0 else Palette.GLOW_TEAL, 2)
			Sfx.play("hum", 1.0 + randf() * 0.1, -6.0, 0.0)
		return
	var tapped := _pull_time < WIND_TAP
	_stop_pull()
	if tapped:
		scan()


func _stop_pull() -> void:
	if _pulling != null and is_instance_valid(_pulling) and _pulling.has_method("release"):
		_pulling.call("release")
	_pulling = null


# --- Lamp ----------------------------------------------------------------------

## The dark room or tunnel he's in, if any.
func _dark_area() -> DarkArea:
	for node in get_tree().get_nodes_in_group("dark_areas"):
		var area := node as DarkArea
		if area.holds(global_position):
			return area
	return null


func lamp_is_on() -> bool:
	return _lamp_on


## With his lamp back, his screen shines inside a dark area: it lights the
## dark round him and throws the beam.
func _update_lamp() -> void:
	var on := has_part("lamp") and is_inside_tree() and _dark_area() != null
	if on != _lamp_on:
		_lamp_on = on
		_beam.visible = on
		_lamp_light.visible = on
		if on:
			Sfx.play("click", 1.4, -4.0, 0.0)
		else:
			_clear_glow()
	if not on:
		return
	var from := _screen.global_position + get_facing_direction() * 0.06
	var skip: Array[RID] = [get_rid()]
	_beam.shine(from, get_facing_direction(), skip)
	RenderingServer.global_shader_parameter_set("lamp_glow", Vector4(from.x, from.y, from.z, LAMP_RADIUS))
	var end := _beam.end_point()
	RenderingServer.global_shader_parameter_set("beam_glow", Vector4(end.x, end.y, end.z, BEAM_END_RADIUS))


func _clear_glow() -> void:
	RenderingServer.global_shader_parameter_set("lamp_glow", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("beam_glow", Vector4.ZERO)


func _exit_tree() -> void:
	if _lamp_on:
		_clear_glow()


func _on_parts_changed() -> void:
	can_hover = has_part("jets")
	if _hood:
		_hood.visible = has_part("lamp")
		_speaker.visible = has_part("speaker")
		_magnet.visible = has_part("magnet")
	if not has_part("magnet"):
		_stop_pull()
	if _cans_mesh:
		_cans_mesh.visible = can_hover
	var plug := has_part("plug")
	if _tail_mesh:
		_tail_mesh.visible = plug
	if not plug:
		unplug()
	if _spring_mesh:
		_spring_mesh.visible = can_spring()
		_peg_mesh.visible = not can_spring()
	if not can_spring():
		_winding = false


# --- Sockets -------------------------------------------------------------------

## The nearest free socket close enough to plug into, if he has his plug.
func socket_in_reach() -> PowerSocket:
	if not has_part("plug") or not is_on_floor():
		return null
	var best: PowerSocket = null
	var best_dist := PLUG_REACH
	for node in get_tree().get_nodes_in_group("sockets"):
		var socket := node as PowerSocket
		if socket == null or socket.is_taken():
			continue
		var to := socket.plug_point() - global_position
		if absf(to.y) > 1.0:
			continue
		var dist := Vector2(to.x, to.z).length()
		if dist < best_dist:
			best_dist = dist
			best = socket
	return best


## Backs up to the socket with his tail in it and powers it until unplug().
func plug_into(socket: PowerSocket) -> void:
	if _socket != null or socket.is_taken():
		return
	var out := socket.outward()
	var spot := socket.plug_point() + out * Vector2(_plug_rest.x, _plug_rest.z).length()
	spot.y = global_position.y
	_socket = socket
	anchored = true
	velocity = Vector3.ZERO
	set_facing(atan2(out.x, out.z))
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(self, "global_position", spot, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_squash = Vector3(1.15, 0.85, 1.15)
	socket.plug_in(self)
	emote_happy(1.0)


func unplug() -> void:
	if _socket == null:
		return
	var socket := _socket
	_socket = null
	anchored = false
	socket.pull_out()


func is_plugged_in() -> bool:
	return _socket != null


func _teleport_to_partner() -> void:
	unplug()
	super()


func _respawn() -> void:
	unplug()
	_winding = false
	_stop_pull()
	super()


func _before_hit() -> void:
	unplug()
	_winding = false
	_stop_pull()


## The Barker's face on the screen for a while, when he talks over the
## fair's channel.
func show_broadcast(seconds: float) -> void:
	_broadcast_left = maxf(_broadcast_left, seconds)
	_screen.glitch(0.4)


## Radar sweep: reveals hidden gears nearby, or shows a trail of sparks
## pointing toward a part of his still lying about, or else the closest
## hidden gear. With his speaker back it comes with a bark.
func scan() -> void:
	if _scan_cooldown > 0.0:
		return
	_scan_cooldown = 1.0
	play_action("signature", 1.2)
	Sfx.play("scan", 1.0)
	var heard := bark() if has_part("speaker") else 0
	Fx.ring_pop(self, global_position + Vector3.UP * 0.1, SCREEN_GLOW, SCAN_RADIUS * 2.0)
	# The sweep scrambles the Barker's wind-ups in range for a few seconds.
	for minion: Node3D in get_tree().get_nodes_in_group("jammable"):
		if global_position.distance_to(minion.global_position) <= SCAN_RADIUS:
			minion.call("jam", self)
	var found := false
	var nearest: Node3D = null
	var nearest_dist := INF
	for gear: Node3D in get_tree().get_nodes_in_group("hidden_gears"):
		var d := global_position.distance_to(gear.global_position)
		if d <= SCAN_RADIUS:
			gear.call("reveal")
			found = true
		elif d < nearest_dist:
			nearest_dist = d
			nearest = gear
	# A missing part matters more than any gear, so the sparks point to it first.
	if not found:
		var part_dist := INF
		for part: Node3D in get_tree().get_nodes_in_group("bud_parts"):
			var d := global_position.distance_to(part.global_position)
			if d < part_dist and d < 35.0:
				part_dist = d
				nearest = part
				nearest_dist = d
	if found:
		emote_happy(1.5)
		Sfx.play("bark", 1.0, 0.0, 0.08)
	elif heard > 0:
		emote_happy(1.0)
	elif nearest != null and nearest_dist < 35.0:
		_sparkle_trail(nearest.global_position)
		get_tree().call_group("hud", "show_hint", "Something's out that way. Follow the sparks.", 2.5)
	else:
		get_tree().call_group("hud", "show_hint", "Nothing hidden around here.", 2.5)


## A bark through his speaker. Anything in the "barkable" group within
## BARK_RANGE that he has a clear line to gets barked(self): it has
## bark_target(), the point the line runs to. Returns how many heard it.
func bark() -> int:
	var head := _screen.global_position
	Sfx.play("bigbark", 1.0, 0.0, 0.04)
	Fx.ring_pop(self, head, Palette.SIGNAL, 3.0)
	Fx.ring_pop(self, global_position + Vector3.UP * 0.1, Palette.SIGNAL, BARK_RANGE * 2.0)
	if _speaker.visible:
		Fx.sparkle(self, _speaker.global_position, Palette.SIGNAL, 8)
	_screen.glitch(0.15)
	var heard := 0
	var space := get_world_3d().direct_space_state
	for node in get_tree().get_nodes_in_group("barkable"):
		var target := node as Node3D
		var at: Vector3 = target.call("bark_target")
		if head.distance_to(at) > BARK_RANGE:
			continue
		var query := PhysicsRayQueryParameters3D.create(head, at, 1, [get_rid()])
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and hit["collider"] != target:
			continue
		target.call("barked", self)
		heard += 1
	return heard


func _sparkle_trail(target: Vector3) -> void:
	var start := global_position + Vector3.UP * 0.4
	var dir := target - start
	var steps := mini(int(dir.length() / 1.5), 10)
	for i in range(1, steps + 1):
		var p := start + dir.normalized() * 1.5 * i
		get_tree().create_timer(0.08 * i).timeout.connect(func() -> void: Fx.sparkle(self, p, SCREEN_GLOW, 5))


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
	var m := {
		"paint": Toon.cloth(PAINT, 0.3),
		"cream": Toon.cloth(CREAM, 0.25),
		"plastic": Toon.cloth(PLASTIC, 0.35),
		"bezel": Toon.cloth(BEZEL, 0.3),
		"iron": Toon.metal(IRON, 0.6),
		"chrome": Toon.metal(CHROME),
		"rubber": Toon.cloth(RUBBER, 0.1),
		"rust": Toon.cloth(RUST, 0.05),
		"brass": Toon.metal(BRASS, 0.8),
		"glow": Toon.glow(SCREEN_GLOW),
		"jet": Toon.glow(SCREEN_GLOW, 0.8),
	}
	# The model and its skeleton come from tools/blender/bud.py; the rig
	# gives every bone a pivot for the animation code below to move.
	_rig = ModelRig.new()
	_rig.build(root, MODEL, m)
	_body = _rig.joint("body")
	_head = _rig.joint("head")
	_head_look = _rig.joint("head_look")
	_dish = _rig.joint("dish")
	_dish_axis = _rig.joint("dish_tip").position.normalized()
	_flap = _rig.joint("flap")
	_plug = _rig.joint("plug")
	_legs.clear()
	for leg_name: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		_legs.append(_rig.joint(leg_name))
	_hip_y = _legs[0].position.y
	_tail.clear()
	var i := 0
	while _rig.has_joint("tail%d" % i):
		_tail.append(_rig.joint("tail%d" % i))
		i += 1
	_jets.clear()
	_flames.clear()
	for side: String in ["l", "r"]:
		_jets.append(_rig.joint("jet_" + side))
		var flame := _rig.mesh("jet_%s_mesh" % side)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visible = false
		_flames.append(flame)

	_cans_mesh = _rig.mesh("cans_mesh")
	_tail_mesh = _rig.mesh("tail_mesh")
	_spring_mesh = _rig.mesh("spring_mesh")
	_peg_mesh = _rig.mesh("peg_mesh")
	_peg_mesh.visible = false
	_plug_rest = root.to_local(_plug.global_position)

	_screen = BudScreen.new()
	_screen.setup(SCREEN_SIZE, SCREEN_GLOW)
	_rig.joint("screen").add_child(_screen)
	_build_trail()
	_build_new_parts(m)


## The parts the later levels give back, built here rather than in the model:
## a brass hood over the screen for the lamp, a horn speaker on his left
## side and a horseshoe magnet under his chin.
func _build_new_parts(m: Dictionary) -> void:
	_hood = _pivot(_rig.joint("screen"), Vector3(0, SCREEN_SIZE.y * 0.5 + 0.045, 0.03))
	_part(_hood, Toon.rounded_box(Vector3(SCREEN_SIZE.x + 0.08, 0.022, 0.1), 0.01, 2), m["brass"], Vector3.ZERO,
			Vector3.ONE, Vector3(0.35, 0, 0))
	_part(_hood, Toon.sphere(0.022), m["glow"], Vector3(0, 0.02, -0.03))
	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = Color(0.75, 1.0, 1.0)
	_lamp_light.light_energy = 1.2
	_lamp_light.omni_range = 4.5
	_lamp_light.shadow_enabled = false
	_lamp_light.visible = false
	_rig.joint("screen").add_child(_lamp_light)
	_lamp_light.position = Vector3(0, 0, 0.25)
	_beam = LampBeam.new()
	_beam.visible = false
	add_child(_beam)

	var body := _rig.joint("body")
	_speaker = _pivot(body, Vector3(0.19, 0.47, 0.1))
	_part(_speaker, Toon.rounded_box(Vector3(0.07, 0.08, 0.08), 0.015, 2), m["iron"], Vector3.ZERO)
	_part(_speaker, Toon.cylinder(0.075, 0.018, 0.16), m["brass"], Vector3(0.02, 0.02, 0.1), Vector3.ONE,
			Vector3(PI / 2 - 0.25, 0, -0.2))
	_part(_speaker, Toon.cylinder(0.06, 0.06, 0.01), m["rubber"], Vector3(0.04, 0.06, 0.18), Vector3.ONE,
			Vector3(PI / 2 - 0.25, 0, -0.2))

	_magnet = _pivot(body, Vector3(0, 0.37, 0.25))
	var red := Toon.metal(Palette.RED, 0.5)
	var tip: Material = m["chrome"]
	_part(_magnet, Toon.rounded_box(Vector3(0.17, 0.05, 0.05), 0.02, 2), red, Vector3(0, 0, 0.0))
	for x: float in [-0.06, 0.06]:
		_part(_magnet, Toon.rounded_box(Vector3(0.05, 0.05, 0.11), 0.015, 2), red, Vector3(x, 0, 0.06))
		_part(_magnet, Toon.rounded_box(Vector3(0.052, 0.052, 0.035), 0.01, 2), tip, Vector3(x, 0, 0.125))


func _build_trail() -> void:
	_trail = CPUParticles3D.new()
	_trail.emitting = false
	_trail.amount = 32
	_trail.lifetime = 0.4
	_trail.local_coords = false
	var dot := SphereMesh.new()
	dot.radius = 0.04
	dot.height = 0.08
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
	fade.colors = PackedColorArray([Color(SCREEN_GLOW, 1.0), Color(1, 1, 1, 0)])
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
	_trail.position = (_jets[0].position + _jets[1].position) * 0.5


# --- Animate -------------------------------------------------------------------

func _animate(delta: float, horizontal_speed: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	var t := clampf(horizontal_speed / move_speed, 0.0, 1.0)
	var grounded := is_on_floor()
	_happy_left = maxf(_happy_left - delta, 0.0)
	var happy := _happy_left > 0.0
	if action != _action_seen:
		_action_seen = action
		_spark_timer = 0.0
		if action == "ko":
			_screen.glitch(0.5)
			Fx.dust(self, global_position + Vector3.UP * 0.5, 8, true)
		elif action == "hurt":
			_screen.glitch(0.3)
		elif action == "victory":
			Sfx.play("bark", 1.0, 0.0, 0.08)

	# Pose targets; each state below overrides what it needs.
	var lift := sin(anim_time * 3.0) * 0.006
	var pitch := 0.0
	var roll := 0.0
	var pivot_z := 0.0
	var legs: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var spring := 1.0
	var nod := 0.0
	var ear := 0.35
	var dish_speed := 1.2
	var wag_speed := 10.0
	var wag_size := 0.45
	var tail_lift := 0.5
	var face := "happy" if happy else "open"
	var look_px := Vector2.ZERO

	_update_fidget(delta, grounded and t < 0.1 and action == "" and not hold_still and _socket == null)
	if action == "signature":
		# Scan: sit, dish spinning, radar on the screen.
		pivot_z = 0.15
		pitch = -0.28
		legs[0] = Vector3(-0.25, 0, 0)
		legs[1] = Vector3(-0.25, 0, 0)
		legs[2] = Vector3(-1.0, 0, 0.1)
		legs[3] = Vector3(-1.0, 0, -0.1)
		spring = 0.8
		nod = -0.25
		ear = 0.1
		dish_speed = 28.0
		tail_lift = 0.9
		wag_speed = 4.0
		face = "scan"
	elif action == "victory":
		var a := action_time
		face = "happy"
		wag_speed = 30.0
		wag_size = 0.9
		tail_lift = 1.0
		if a < 0.25:
			lift = -0.05
		elif a < 1.5:
			# Up on his back legs, front paws going, plug sparking.
			pivot_z = -0.16
			pitch = -1.05
			lift = 0.03 + absf(sin(a * 9.0)) * 0.05
			legs[0] = Vector3(-0.9 + sin(a * 22.0) * 0.6, 0, 0)
			legs[1] = Vector3(-0.9 - sin(a * 22.0) * 0.6, 0, 0)
			legs[2] = Vector3(0.95, 0, 0.05)
			legs[3] = Vector3(0.95, 0, -0.05)
			spring = 0.75 + absf(sin(a * 9.0)) * 0.35
			nod = 0.5
			ear = 1.2
			_spark_timer -= delta
			if _spark_timer <= 0.0 and has_part("plug"):
				_spark_timer = 0.18
				Fx.sparkle(self, _plug.global_position, Color(1.0, 0.85, 0.4), 6)
	elif action == "hurt":
		# Thrown back by a hit: rocked up on his back legs, screen fizzing.
		pitch = -0.45
		pivot_z = -0.1
		legs[0] = Vector3(-0.7, 0, 0.15)
		legs[1] = Vector3(-0.7, 0, -0.15)
		legs[2] = Vector3(0.4, 0, 0.1)
		legs[3] = Vector3(0.4, 0, -0.1)
		ear = 1.3
		tail_lift = 1.0
		wag_speed = 0.0
		face = "dizzy"
	elif action == "ko":
		var a := action_time
		if a < 1.9:
			# Over on his side, legs stiff, screen dead.
			roll = 1.9
			lift = -0.13
			for i in 4:
				var jitter := sin(anim_time * 37.0 + i * 1.7) * 0.08 if fmod(a, 0.7) < 0.15 else 0.0
				legs[i] = Vector3((-0.35 if i < 2 else 0.35) + jitter, 0, 0)
			spring = 1.15
			nod = 0.1
			ear = 1.4
			wag_size = 0.0
			tail_lift = -0.2
			face = "dizzy" if a < 0.55 else "nosignal"
		else:
			face = "blink"
			roll = sin(a * 30.0) * 0.12
	elif carried_by != null:
		# Held up overhead: legs dangling and paddling, tail going.
		for i in 4:
			legs[i] = Vector3(0.35 + sin(anim_time * 9.0 + i * 1.3) * 0.25, 0, 0)
		ear = 1.2
		wag_speed = 26.0
		wag_size = 0.7
		tail_lift = 0.6
		face = "happy"
	elif not grounded:
		if is_hovering:
			for i in 4:
				legs[i] = Vector3(0.35 if i < 2 else -0.35, 0, 0)
			ear = 1.3 + sin(anim_time * 30.0) * 0.2
			face = "wide"
			look_px = Vector2(0, 1)
		elif velocity.y > 0.0:
			legs[0] = Vector3(-0.8, 0, 0)
			legs[1] = Vector3(-0.7, 0, 0)
			legs[2] = Vector3(0.8, 0, 0)
			legs[3] = Vector3(0.7, 0, 0)
			spring = 1.25
			ear = 1.1
			face = "wide"
		else:
			legs[0] = Vector3(-0.3, 0, 0.1)
			legs[1] = Vector3(-0.3, 0, -0.1)
			legs[2] = Vector3(0.35, 0, 0.1)
			legs[3] = Vector3(0.35, 0, -0.1)
			ear = 1.0
			face = "open"
			look_px = Vector2(0, 2)
		tail_lift = 1.0
	elif t > 0.08:
		# Gallop: front pair, then back pair; the spring leg takes the landing.
		_trot += delta * (6.0 + 12.0 * t)
		var f := sin(_trot) * 0.85 * t
		var b := sin(_trot + PI * 0.85) * 0.85 * t
		legs[0] = Vector3(f, 0, 0)
		legs[1] = Vector3(sin(_trot - 0.35) * 0.85 * t, 0, 0)
		legs[2] = Vector3(b, 0, 0)
		legs[3] = Vector3(sin(_trot + PI * 0.85 - 0.35) * 0.85 * t, 0, 0)
		spring = 1.0 - maxf(0.0, -sin(_trot + PI * 0.85)) * 0.25 * t
		pitch = sin(_trot) * 0.08 * t
		lift = absf(sin(_trot)) * 0.05 * t
		ear = 0.9 + sin(_trot * 2.0) * 0.2
		wag_speed = 22.0
		tail_lift = 0.2
		face = "happy" if happy else ("wide" if t > 0.7 else "open")
	else:
		# Idle: look about, twitch the flap ear, the odd fidget.
		_idle_time += delta
		_look_timer -= delta
		if hold_still:
			_look_target = Vector2.ZERO
		elif _look_timer <= 0.0:
			_look_timer = randf_range(1.2, 3.0)
			_look_target = Vector2(randf_range(-0.6, 0.6), randf_range(-0.25, 0.25) if randf() < 0.5 else 0.0) if _idle_time > 1.0 else Vector2.ZERO
		look_px = Vector2(_look_target.x * 4.0, -_look_target.y * 4.0)
		match _fidget:
			"scratch":
				pivot_z = 0.15
				pitch = -0.22
				legs[2] = Vector3(-1.55 + sin(_fidget_time * 28.0) * 0.25, 0, 0.35)
				spring = 1.0 + sin(_fidget_time * 28.0) * 0.18
				legs[3] = Vector3(-0.6, 0, 0)
				_look_target = Vector2(0.3, 0.35)
				face = "happy"
				wag_speed = 18.0
			"chase":
				_turn += delta * 9.0
				_trot += delta * 14.0
				for i in 4:
					legs[i] = Vector3(sin(_trot + i * 1.6) * 0.5, 0, 0)
				face = "wide"
				wag_speed = 30.0
				wag_size = 0.8
			"glitch":
				face = "dizzy"
				nod = sin(_fidget_time * 40.0) * 0.12

	if _fidget != "chase":
		_turn = lerp_angle(_turn, 0.0, k)
	if t > 0.08 or not grounded or action != "":
		_idle_time = 0.0
		if action == "":
			_look_target = Vector2.ZERO

	var wound := wind_amount()
	if wound >= 0.0 and grounded:
		# Winding the spring: rump down on the coiled leg, trembling more the
		# tighter it gets.
		var shake := sin(anim_time * 60.0) * 0.03 * wound
		pivot_z = 0.15
		pitch = -0.12 - 0.22 * wound + shake
		lift = -0.03 * wound
		legs[0] = Vector3(-0.2, 0, 0)
		legs[1] = Vector3(-0.2, 0, 0)
		legs[2] = Vector3(-0.35 * wound, 0, 0.05)
		legs[3] = Vector3(-0.5 - 0.3 * wound, 0, -0.05)
		spring = 0.85 - 0.4 * wound
		ear = 0.2
		tail_lift = 1.0
		wag_size = 0.1
		face = "wide" if wound >= 1.0 else "angry"

	if is_pulling() and grounded:
		# Braced against the pull, front paws dug in, dish going.
		pitch = 0.16
		legs[0] = Vector3(0.45, 0, 0.1)
		legs[1] = Vector3(0.45, 0, -0.1)
		legs[2] = Vector3(-0.3, 0, 0.1)
		legs[3] = Vector3(-0.3, 0, -0.1)
		dish_speed = 20.0
		ear = 1.0
		tail_lift = 1.0
		wag_size = 0.15
		face = "angry"

	if not can_spring():
		# The pipe standing in for the spring doesn't give.
		spring = 1.0

	if _socket != null:
		# Plugged in: the cable held out straight into the socket, a bolt on
		# the screen.
		wag_size = 0.03
		tail_lift = 0.0
		ear = 1.0
		dish_speed = 6.0
		face = "power"
	if _broadcast_left > 0.0:
		face = "barker"
		look_px = Vector2.ZERO

	# Body: pitch and roll about the hips so the feet stay planted.
	_pitch = lerpf(_pitch, pitch, k)
	_roll = lerpf(_roll, roll, k * 0.8)
	_lift = lerpf(_lift, lift, k)
	_pivot_z = lerpf(_pivot_z, pivot_z, k)
	var basis := Basis.from_euler(Vector3(_pitch, _turn, _roll))
	var pivot := Vector3(0, lerpf(_hip_y, 0.43, clampf(absf(_roll), 0.0, 1.0)), _pivot_z)
	_body.transform = Transform3D(basis, pivot - basis * pivot + Vector3(0, _lift, 0))

	for i in 4:
		_drive(_legs[i], legs[i], k)
	_legs[2].scale.y = lerpf(_legs[2].scale.y, spring, k)

	var kl := 1.0 - exp(-6.0 * delta)
	_head.rotation.x = lerpf(_head.rotation.x, nod, k)
	_head_look.rotation.y = lerpf(_head_look.rotation.y, _look_target.x, kl)
	_head_look.rotation.z = lerpf(_head_look.rotation.z, _look_target.y, kl)
	_flap.rotation.z = lerpf(_flap.rotation.z, -ear, k)
	_dish_angle = wrapf(_dish_angle + dish_speed * delta, 0.0, TAU)
	_dish.basis = Basis(_dish_axis, _dish_angle)

	# Tail: a wave runs down the cable.
	for i in _tail.size():
		var seg := _tail[i]
		var wave := sin(anim_time * wag_speed - i * 0.7) * wag_size
		var up := tail_lift * (0.5 if i == 0 else 0.12)
		seg.rotation.y = lerpf(seg.rotation.y, wave * (0.35 if i == 0 else 0.25), k)
		seg.rotation.x = lerpf(seg.rotation.x, up, k)

	# Jets.
	_trail.emitting = is_hovering
	for j in _jets.size():
		_flames[j].visible = is_hovering
		if is_hovering:
			_jets[j].scale = Vector3(1.0, 0.8 + randf() * 0.5, 1.0)

	# Screen: forced expression, else blink on top of whatever he's feeling.
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(1.8, 4.0)
		_blink_left = 0.12
	_blink_left = maxf(_blink_left - delta, 0.0)
	if expression_override != "":
		face = expression_override
		look_px = Vector2.ZERO
	elif _blink_left > 0.0 and face in ["open", "wide", "angry", "sad"]:
		face = "blink"
	_screen.show_face(face)
	_screen.look(look_px)


func _update_fidget(delta: float, can_fidget: bool) -> void:
	if _fidget != "":
		_fidget_time += delta
		var length := 1.6 if _fidget != "glitch" else 0.9
		if _fidget_time >= length or not can_fidget:
			_fidget = ""
		return
	if not can_fidget:
		_fidget_timer = maxf(_fidget_timer, 2.0)
		return
	_fidget_timer -= delta
	if _fidget_timer <= 0.0:
		_fidget_timer = randf_range(4.0, 7.0)
		start_fidget(FIDGETS.pick_random())


## Starts an idle fidget by name ("scratch", "chase" or "glitch").
func start_fidget(fidget_name: String) -> void:
	_fidget = fidget_name
	_fidget_time = 0.0
	if fidget_name == "glitch":
		_screen.glitch(0.6)
