extends Node3D
## Automated checks for the level mechanics: builds each piece on a test
## floor, drives Raff and Bud as puppets and checks the outcome. Prints one
## line per check and quits with exit code 1 if any fail. Run it headless:
##   godot --headless --path . res://scenes/dev/mechanics_test.tscn
## Add `-- --only=ghost,mirrors` to run just the groups whose names contain
## one of those words.

const RAFF_SCENE := preload("res://scenes/characters/raff.tscn")
const BUD_SCENE := preload("res://scenes/characters/bud.tscn")
const MAIN_SCENE := "res://scenes/main.tscn"
const GATE_SCRIPT := preload("res://scripts/level/gate.gd")
const PAW_SCRIPT := preload("res://scripts/level/paw_switch.gd")
const GEAR_SCRIPT := preload("res://scripts/level/gear.gd")
const GOAL_SCRIPT := preload("res://scripts/level/goal_flag.gd")
const MOVING_SCRIPT := preload("res://scripts/level/moving_platform.gd")
const FOLD_SCRIPT := preload("res://scripts/level/fold_panel.gd")
const MAGNET_SCRIPT := preload("res://scripts/level/magnet_cart.gd")

var _failures := 0
var _only: PackedStringArray = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",", false)
	await _run()
	print("mechanics_test: %s%s" % ["all passed" if _failures == 0 else "%d failed" % _failures,
			"" if _only.is_empty() else " (only %s)" % ", ".join(_only)])
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	if _want("crate"):
		_ran(await _test_crate(), "crate")
	if _want("striker"):
		_ran(await _test_striker(), "striker")
	if _want("paw plate"):
		_ran(await _test_paw_plate(), "paw plate")
	if _want("scan"):
		_ran(await _test_scan(), "scan")
	if _want("jets"):
		_ran(await _test_jets(), "jets")
	if _want("part pickup"):
		_ran(await _test_part_pickup(), "part pickup")
	if _want("socket"):
		_ran(await _test_socket(), "socket")
	if _want("platform resumes"):
		_ran(await _test_platform_resumes(), "platform resumes")
	if _want("goal lock"):
		_ran(await _test_goal_lock(), "goal lock")
	if _want("slam"):
		_ran(await _test_slam(), "slam")
	if _want("spring"):
		_ran(await _test_spring(), "spring")
	if _want("carousel"):
		_ran(await _test_carousel(), "carousel")
	if _want("hidden part"):
		_ran(await _test_hidden_part(), "hidden part")
	if _want("jump takeoff"):
		_ran(await _test_jump_takeoff(), "jump takeoff")
	if _want("reach"):
		_ran(await _test_reach(), "reach")
	if _want("follow"):
		_ran(await _test_follow(), "follow")
	if _want("follow ferry"):
		_ran(await _test_follow_ferry(), "follow ferry")
	if _want("hits"):
		_ran(await _test_hits(), "hits")
	if _want("loose gears"):
		_ran(await _test_loose_gears(), "loose gears")
	if _want("checkpoint"):
		_ran(await _test_checkpoint(), "checkpoint")
	if _want("steam vent"):
		_ran(await _test_steam_vent(), "steam vent")
	if _want("spark coil"):
		_ran(await _test_spark_coil(), "spark coil")
	if _want("storm gust"):
		_ran(await _test_gust(), "storm gust")
	if _want("wind-up"):
		_ran(await _test_windup(), "wind-up")
	if _want("hit in game"):
		_ran(await _test_hit_in_game(), "hit in game")
	if _want("lamp"):
		_ran(await _test_lamp(), "lamp")
	if _want("fold panel"):
		_ran(await _test_fold_panel(), "fold panel")
	if _want("bark"):
		_ran(await _test_bark(), "bark")
	if _want("magnet"):
		_ran(await _test_magnet(), "magnet")
	if _want("throw"):
		_ran(await _test_throw(), "throw")
	if _want("ghost"):
		_ran(await _test_ghost(), "ghost")
	if _want("big wheel"):
		_ran(await _test_wheel(), "big wheel")
	if _want("Hall of Mirrors walkthrough"):
		_ran(await _test_mirrors_level(), "Hall of Mirrors walkthrough")
	if _want("Ghost Train walkthrough"):
		_ran(await _test_ghost_train_level(), "Ghost Train walkthrough")
	if _want("Big Wheel walkthrough"):
		_ran(await _test_big_wheel_level(), "Big Wheel walkthrough")
	if _want("Rigging walkthrough"):
		_ran(await _test_rigging_level(), "Rigging walkthrough")
	if _want("Big Top walkthrough"):
		_ran(await _test_bigtop_level(), "Big Top walkthrough")
	for i in Levels.LIST.size():
		if Levels.is_available(i):
			var id := String(Levels.LIST[i]["id"])
			if _want("level '%s'" % id):
				_ran(await _test_level_loads(id), "level '%s'" % id)
	if _want("parts in levels"):
		_ran(_test_parts_have_levels(), "parts in levels")


## Whether `--only` leaves the group named `what` in.
func _want(what: String) -> bool:
	if _only.is_empty():
		return true
	for word in _only:
		if what.to_lower().contains(word.to_lower()):
			return true
	return false


## Every check function returns true from its last line. A script error
## stops it early and the caller gets null instead, which counts as a failure.
func _ran(finished: Variant, what: String) -> void:
	if finished != true:
		_check(false, "the %s checks ran to the end" % what)


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


## A fresh stage: a floor and nothing else. Freed by _clear().
func _stage() -> Node3D:
	var stage := Node3D.new()
	add_child(stage)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 20)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	stage.add_child(floor_body)
	return stage


func _clear(stage: Node3D) -> void:
	stage.queue_free()
	await get_tree().physics_frame


func _puppet(scene: PackedScene, stage: Node3D, pos: Vector3, yaw: float) -> PlayableCharacter:
	var c: PlayableCharacter = scene.instantiate()
	c.puppet = true
	# Position first: added at the origin, a character overlaps whatever is
	# there for a physics step before place_at moves it.
	c.position = pos
	stage.add_child(c)
	c.place_at(pos)
	c.set_facing(yaw)
	return c


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


## Holds the ability button for `seconds`, as a player would, then lets go.
## The press goes through use_ability() directly, since a just-pressed check
## can miss an action pressed from a timer.
func _hold_ability(c: PlayableCharacter, seconds: float) -> void:
	Input.action_press("ability")
	c.call("use_ability")
	await _wait(seconds)
	Input.action_release("ability")
	await get_tree().physics_frame
	await get_tree().physics_frame


## The highest `c` gets above `base` over the next `seconds`.
func _max_rise(c: Node3D, base: float, seconds: float) -> float:
	var top := base
	for frame in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		top = maxf(top, c.global_position.y)
	return top - base


func _test_crate() -> bool:
	var stage := _stage()
	var crate := ScrapCrate.new()
	stage.add_child(crate)
	# A gear inside, the way the first level hides one.
	var gear: Area3D = GEAR_SCRIPT.new()
	gear.position = Vector3(0, 0.7, 0)
	stage.add_child(gear)
	var taken := [false]
	gear.connect("collected", func(_by: Node3D) -> void: taken[0] = true)
	# Raff walks up to the crate's face, as a player would.
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0, 1.8), PI)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(0.8)
	raff.puppet_move = Vector3.ZERO
	_check(raff.global_position.z > 0.7, "crate is solid before the punch")
	_check(not taken[0], "a gear inside a crate can't be reached before the punch")
	var broke := [false]
	crate.broken.connect(func() -> void: broke[0] = true)
	raff.signature()
	await _wait(0.8)
	_check(broke[0], "Raff's punch breaks a crate")
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(0.6)
	_check(taken[0], "the gear can be collected once the crate is gone")
	await _clear(stage)
	return true


func _test_striker() -> bool:
	var stage := _stage()
	var gate: StaticBody3D = GATE_SCRIPT.new()
	gate.position = Vector3(0, 0, -6)
	stage.add_child(gate)
	var striker := HighStriker.new()
	stage.add_child(striker)
	striker.targets = [striker.get_path_to(gate)]
	var bud := _puppet(BUD_SCENE, stage, Vector3(0, 0, 1.2), PI)
	bud.signature()
	await _wait(1.5)
	_check(not bool(gate.get("_open")), "Bud's scan doesn't ring the striker")
	bud.queue_free()
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0, 1.8), PI)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(0.8)
	raff.puppet_move = Vector3.ZERO
	raff.signature()
	await _wait(2.0)
	_check(bool(gate.get("_open")), "Raff's punch rings the striker and opens its gate")
	await _clear(stage)
	return true


func _test_paw_plate() -> bool:
	var stage := _stage()
	var target := _Target.new()
	stage.add_child(target)
	var plate: Area3D = PAW_SCRIPT.new()
	stage.add_child(plate)
	# A typed array: set() quietly ignores an untyped one for this property.
	var paths: Array[NodePath] = [plate.get_path_to(target)]
	plate.set("targets", paths)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0.1, 0), PI)
	raff.set_player_controlled(true)
	await _wait(0.5)
	_check(target.hits == 0, "Raff can't press a paw plate")
	raff.queue_free()
	var bud := _puppet(BUD_SCENE, stage, Vector3(0, 0.1, 0), PI)
	bud.set_player_controlled(true)
	await _wait(0.5)
	_check(target.hits == 1, "Bud presses a paw plate")
	await _clear(stage)
	return true


func _test_scan() -> bool:
	var stage := _stage()
	var near: Area3D = GEAR_SCRIPT.new()
	near.set("hidden", true)
	near.position = Vector3(4, 1, 0)
	stage.add_child(near)
	var far: Area3D = GEAR_SCRIPT.new()
	far.set("hidden", true)
	far.position = Vector3(15, 1, 0)
	stage.add_child(far)
	var bud := _puppet(BUD_SCENE, stage, Vector3.ZERO, 0.0)
	await get_tree().physics_frame
	(bud as Bud).scan()
	await _wait(0.2)
	_check(not near.call("is_concealed") and far.call("is_concealed"), "Bud's scan reveals only gears in range")
	await _clear(stage)
	return true


func _test_jets() -> bool:
	var stage := _stage()
	var bud := _puppet(BUD_SCENE, stage, Vector3.ZERO, 0.0) as Bud
	var hovered := [false, false]
	for k in 2:
		var owned: Array[String] = []
		if k == 1:
			owned.append("jets")
		bud.apply_parts(owned)
		await _wait(0.3)
		bud.puppet_jump_held = true
		bud.puppet_jump()
		for frame in 60:
			await get_tree().physics_frame
			hovered[k] = hovered[k] or bud.is_hovering
		bud.puppet_jump_held = false
		await _wait(1.0)
	var cans: Node3D = bud.get("_cans_mesh")
	_check(not hovered[0] and hovered[1], "Bud hovers only once he has his jets")
	_check(cans.visible, "Bud's jets show on him once he has them")
	await _clear(stage)
	return true


func _test_part_pickup() -> bool:
	var stage := _stage()
	var part := BudPart.new()
	part.part_id = "plug"
	part.position = Vector3(0, 1, -2)
	stage.add_child(part)
	var got := [""]
	part.collected.connect(func(id: String, _by: PlayableCharacter) -> void: got[0] = id)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0, 1), PI)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(0.8)
	_check(got[0] == "plug" and not part.is_in_group("bud_parts"), "either character picks up one of Bud's parts")
	await _clear(stage)
	return true


func _test_socket() -> bool:
	var stage := _stage()
	var target := _Target.new()
	stage.add_child(target)
	var socket := PowerSocket.new()
	socket.position = Vector3(0, 0, -3)
	stage.add_child(socket)
	var paths: Array[NodePath] = [socket.get_path_to(target)]
	socket.targets = paths
	var bud := _puppet(BUD_SCENE, stage, Vector3(0, 0, -1.8), 0.0) as Bud
	var none: Array[String] = []
	bud.apply_parts(none)
	await _wait(0.4)
	bud.use_ability()
	await _wait(0.2)
	_check(not bud.is_plugged_in() and target.hits == 0, "Bud can't plug in without his tail")
	var plug: Array[String] = ["plug"]
	bud.apply_parts(plug)
	await _wait(1.2)
	bud.use_ability()
	await _wait(0.4)
	_check(bud.is_plugged_in() and target.hits == 1, "Bud plugs into a socket and powers its targets")
	var tip: Node3D = bud.get("_plug")
	_check(tip.global_position.distance_to(socket.plug_point()) < 0.15,
			"his plug ends up in the socket (%.2f m off)" % tip.global_position.distance_to(socket.plug_point()))
	var held := bud.global_position
	bud.puppet_move = Vector3(0, 0, 1)
	await _wait(0.5)
	bud.puppet_move = Vector3.ZERO
	_check(bud.global_position.distance_to(held) < 0.05, "plugged in, Bud stays put")
	bud.use_ability()
	await _wait(0.2)
	_check(not bud.is_plugged_in() and target.offs == 1, "unplugging switches the targets off again")
	await _clear(stage)
	return true


func _test_platform_resumes() -> bool:
	var stage := _stage()
	var lift: Node3D = MOVING_SCRIPT.new()
	lift.set("offset", Vector3(0, 4, 0))
	lift.set("period", 4.0)
	lift.set("active", false)
	lift.position = Vector3(5, 0.5, 0)
	stage.add_child(lift)
	lift.call("activate")
	await _wait(1.0)
	lift.call("deactivate")
	var stopped := lift.position
	await _wait(0.5)
	var still := lift.position.distance_to(stopped) < 0.001
	lift.call("activate")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(stopped.y > 0.6 and still and lift.position.distance_to(stopped) < 0.1,
			"a lift stops where it is when switched off and carries on from there")
	await _clear(stage)
	return true


func _test_goal_lock() -> bool:
	var stage := _stage()
	var goal: Area3D = GOAL_SCRIPT.new()
	goal.set("locked_hint", "Not yet.")
	stage.add_child(goal)
	var reached := [false]
	goal.connect("reached", func(_by: PlayableCharacter) -> void: reached[0] = true)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0.6, 0.1, 0.6), 0.0)
	raff.set_player_controlled(true)
	await _wait(0.5)
	var stayed_locked: bool = not reached[0]
	goal.call("unlock")
	await _wait(0.2)
	_check(stayed_locked and reached[0], "a locked goal won't finish the level until it's unlocked")
	await _clear(stage)
	return true


func _test_slam() -> bool:
	var stage := _stage()
	var boards := CrackedBoards.new()
	boards.position = Vector3(0, 1.5, 0)
	stage.add_child(boards)
	var target := _Target.new()
	stage.add_child(target)
	var plate := SlamPlate.new()
	plate.position = Vector3(5, 0, 0)
	stage.add_child(plate)
	var paths: Array[NodePath] = [plate.get_path_to(target)]
	plate.targets = paths
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 1.6, 0), 0.0) as Raff
	var none: Array[String] = []
	raff.apply_parts(none)
	await _wait(0.4)
	raff.puppet_jump()
	await _wait(0.3)
	raff.slam()
	await _wait(1.0)
	_check(not boards.is_broken() and raff.global_position.y > 1.2, "without the striker's weight Raff can't slam")
	var slam: Array[String] = ["slam"]
	raff.apply_parts(slam)
	var weight: Node3D = raff.get("_weight")
	_check(weight.visible, "the weight shows on Raff's gauntlet once he has it")
	raff.puppet_jump()
	await _wait(0.3)
	raff.slam()
	await _wait(1.2)
	_check(boards.is_broken() and raff.global_position.y < 0.5, "Raff's slam breaks cracked boards and drops him through")
	raff.place_at(Vector3(5, 0.3, 0))
	await _wait(0.5)
	var stood := target.hits
	raff.puppet_jump()
	await _wait(0.3)
	raff.slam()
	await _wait(1.0)
	_check(stood == 0 and target.hits == 1, "a slam plate ignores Raff standing on it and takes his slam")
	await _clear(stage)
	return true


func _test_spring() -> bool:
	var stage := _stage()
	var bud := _puppet(BUD_SCENE, stage, Vector3.ZERO, 0.0) as Bud
	bud.puppet = false
	bud.set_player_controlled(true)
	var none: Array[String] = []
	bud.apply_parts(none)
	await _wait(0.4)
	var peg: Node3D = bud.get("_peg_mesh")
	var spring_mesh: Node3D = bud.get("_spring_mesh")
	_check(peg.visible and not spring_mesh.visible, "Bud has a peg leg until he gets his spring back")
	var base := bud.global_position.y
	await _hold_ability(bud, 0.8)
	_check(await _max_rise(bud, base, 1.0) < 0.3, "without his spring, holding scan doesn't jump him")
	var spring: Array[String] = ["spring"]
	bud.apply_parts(spring)
	_check(spring_mesh.visible and not peg.visible, "his spring shows on him once he has it")
	await _wait(0.6)
	base = bud.global_position.y
	await _hold_ability(bud, 0.05)
	var scanned := float(bud.get("_scan_cooldown")) > 0.0
	_check(scanned and await _max_rise(bud, base, 1.0) < 0.3, "with his spring, a tap on scan still scans")
	base = bud.global_position.y
	await _hold_ability(bud, 0.25)
	var low := await _max_rise(bud, base, 1.6)
	await _wait(0.4)
	base = bud.global_position.y
	await _hold_ability(bud, 0.9)
	var high := await _max_rise(bud, base, 1.6)
	_check(low > 1.4 and low < high - 1.0, "a short wind springs Bud lower than a long one (%.2f m, %.2f m)" % [low, high])
	_check(high > 3.5, "a full wind springs Bud clear of a 3.4 m ledge (%.2f m)" % high)
	bud.set_player_controlled(false)
	# The ledges Bud springs up to are meant to be out of Raff's reach, and
	# the carousel's drum within it.
	var raff := _puppet(RAFF_SCENE, stage, Vector3(4, 0, 0), 0.0)
	await _wait(0.4)
	base = raff.global_position.y
	raff.puppet_jump_held = true
	raff.puppet_jump()
	var top := base
	for frame in 120:
		await get_tree().physics_frame
		if frame > 5 and raff.velocity.y <= 0.0 and int(raff.get("_air_jumps_left")) > 0:
			raff.puppet_jump()
		top = maxf(top, raff.global_position.y)
	raff.puppet_jump_held = false
	var drum := Carousel.new()
	var need := drum.drum_top() + 0.14 - drum.deck_height
	drum.free()
	_check(top - base > need + 0.2 and top - base < 3.2,
			"Raff's double jump clears the carousel drum from its deck and stays short of 3.4 m (%.2f m)" % (top - base))
	await _clear(stage)
	return true


func _test_carousel() -> bool:
	var stage := _stage()
	var ride := Carousel.new()
	stage.add_child(ride)
	var part := BudPart.new()
	part.part_id = "spring"
	part.position = Vector3(0, ride.drum_top() + 0.5, 0)
	stage.add_child(part)
	var stops: Array[NodePath] = [part.get_path_to(ride)]
	part.stops = stops
	var raff := _puppet(RAFF_SCENE, stage, Vector3(3.0, ride.deck_height + 0.1, 0), 0.0)
	await _wait(0.4)
	var before := raff.global_position
	await _wait(1.0)
	_check(raff.global_position.distance_to(before) > 0.8, "the carousel carries whoever stands on its deck")
	# On top of the drum, where his double jump puts him.
	raff.place_at(Vector3(0.0, ride.drum_top() + 0.3, 0.3))
	await _wait(0.6)
	_check(not part.is_in_group("bud_parts"), "the spring can be taken from the top of the drum")
	await _wait(Carousel.STOP_TIME + 0.5)
	var angle := ride.rotation.y
	await _wait(0.5)
	_check(not ride.is_running() and absf(ride.rotation.y - angle) < 0.001, "taking the spring stops the carousel")
	await _clear(stage)
	return true


func _test_hidden_part() -> bool:
	var stage := _stage()
	var part := BudPart.new()
	part.part_id = "slam"
	part.hidden_until_activated = true
	part.position = Vector3(0, 1, -2)
	stage.add_child(part)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0, -2), 0.0)
	await _wait(0.6)
	var early := not part.is_in_group("bud_parts")
	raff.place_at(Vector3(0, 0, 2))
	part.activate()
	await _wait(1.0)
	raff.place_at(Vector3(0, 0, -2))
	await _wait(0.5)
	_check(not early and not part.is_in_group("bud_parts"), "a part that drops in can't be taken until it has")
	await _clear(stage)
	return true


## Pressing a direction and jump on the same frame carries the jump that way.
func _test_jump_takeoff() -> bool:
	var stage := _stage()
	var raff := _puppet(RAFF_SCENE, stage, Vector3.ZERO, 0.0)
	await _wait(0.4)
	raff.puppet_move = Vector3.RIGHT
	raff.puppet_jump_held = true
	raff.puppet_jump()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var speed := Vector2(raff.velocity.x, raff.velocity.z).length()
	_check(speed > raff.move_speed * 0.95, "a standing jump with a direction held leaves at full speed (%.1f m/s)" % speed)
	await _clear(stage)
	return true


## Floors for a follow course: one static box per AABB, over empty space.
func _course(boxes: Array[AABB]) -> Node3D:
	var stage := Node3D.new()
	add_child(stage)
	for b in boxes:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b.size
		cs.shape = box
		body.position = b.get_center()
		body.add_child(cs)
		stage.add_child(body)
	return stage


## Runs `leader` along `route` as a puppet, jumping when it reaches any
## waypoint listed in `jump_at`, with `follower` on the follow AI. Returns
## whether the follower fell (it respawns, so a dip below the floors is the
## sign), how far behind it ended up once both had stopped, and whether the
## leader reached the end without falling.
func _run_course(leader: PlayableCharacter, follower: PlayableCharacter, route: Array[Vector3], jump_at: Array[int]) -> Dictionary:
	follower.puppet = false
	follower.set_player_controlled(false)
	follower.partner = leader
	leader.partner = follower
	await _wait(0.3)
	var lowest := follower.global_position.y
	var leader_lowest := leader.global_position.y
	var held := 0.0
	var i := 0
	var frames := 0
	while i < route.size() and frames < 900:
		await get_tree().physics_frame
		frames += 1
		lowest = minf(lowest, follower.global_position.y)
		leader_lowest = minf(leader_lowest, leader.global_position.y)
		held = maxf(held - 1.0 / Engine.physics_ticks_per_second, 0.0)
		leader.puppet_jump_held = held > 0.0
		var flat := route[i] - leader.global_position
		flat.y = 0.0
		var takeoff := jump_at.has(i)
		if flat.length() < 0.3 and (leader.is_on_floor() or not takeoff):
			if takeoff and i + 1 < route.size():
				var on := route[i + 1] - leader.global_position
				on.y = 0.0
				leader.puppet_move = on.normalized()
				leader.puppet_jump()
				held = 0.32
			i += 1
			continue
		# Brake into each waypoint the way a careful player would.
		leader.puppet_move = flat.normalized() * clampf(flat.length() / 1.2, 0.3, 1.0)
	leader.puppet_move = Vector3.ZERO
	for frame in 300:
		await get_tree().physics_frame
		lowest = minf(lowest, follower.global_position.y)
	var finish := route[route.size() - 1]
	var arrived := leader_lowest > -1.0 and Vector2(leader.global_position.x - finish.x, leader.global_position.z - finish.z).length() < 0.5
	return {"fell": lowest < -1.0, "behind": follower.global_position.distance_to(leader.global_position), "leader_ok": arrived}


func _test_follow() -> bool:
	# A 3 m gap between two floors.
	var gap: Array[AABB] = [AABB(Vector3(-7, -1, -1.5), Vector3(7, 1, 3)), AABB(Vector3(3, -1, -1.5), Vector3(7, 1, 3))]
	var gap_route: Array[Vector3] = [Vector3(-0.4, 0, 0), Vector3(6, 0, 0)]
	# A walkway 1.2 m wide that turns a corner over the drop.
	var corner: Array[AABB] = [AABB(Vector3(-3, -1, -0.6), Vector3(11.6, 1, 1.2)), AABB(Vector3(7.4, -1, -9), Vector3(1.2, 1, 9.6))]
	var corner_route: Array[Vector3] = [Vector3(8, 0, 0), Vector3(8, 0, -8)]
	# A 1 m step up.
	var step: Array[AABB] = [AABB(Vector3(-7, -1, -1.5), Vector3(16, 1, 3)), AABB(Vector3(2, 0, -1.5), Vector3(7, 1, 3))]
	var step_route: Array[Vector3] = [Vector3(1.2, 0, 0), Vector3(6, 1, 0)]
	# Stepping stones 1.6 m across that zigzag, 1.5 to 2 m apart.
	var stones: Array[AABB] = [AABB(Vector3(-7, -1, -1.5), Vector3(7.5, 1, 3)),
			AABB(Vector3(2.4, -1, 0.2), Vector3(1.6, 1, 1.6)), AABB(Vector3(5.2, -1, -1.8), Vector3(1.6, 1, 1.6)),
			AABB(Vector3(8.0, -1, 0.2), Vector3(1.6, 1, 1.6)), AABB(Vector3(11.0, -1, -1.5), Vector3(6, 1, 3))]
	var stones_route: Array[Vector3] = [Vector3(0.2, 0, 0.5), Vector3(3.2, 0, 1.0), Vector3(3.4, 0, 0.6),
			Vector3(6.0, 0, -1.0), Vector3(6.2, 0, -0.6), Vector3(8.8, 0, 1.0), Vector3(9.4, 0, 0.6), Vector3(14, 0, 0)]
	var stone_jumps: Array[int] = [0, 2, 4, 6]
	# A 1 m rise across a 2.5 m gap.
	var rise: Array[AABB] = [AABB(Vector3(-7, -1, -1.5), Vector3(7, 1, 3)), AABB(Vector3(2.5, 0, -1.5), Vector3(7, 1, 3))]
	var rise_route: Array[Vector3] = [Vector3(-0.3, 0, 0), Vector3(6, 1, 0)]
	var none: Array[int] = []
	var first: Array[int] = [0]
	var courses := [
		["the gap", gap, gap_route, first, Vector3(-3, 0, 0)],
		["the corner", corner, corner_route, none, Vector3(-1, 0, 0)],
		["the step", step, step_route, first, Vector3(-3, 0, 0)],
		["the stepping stones", stones, stones_route, stone_jumps, Vector3(-3, 0, 0)],
		["the rise", rise, rise_route, first, Vector3(-3, 0, 0)],
	]
	for course: Array in courses:
		for leads_raff: bool in [true, false]:
			var stage := _course(course[1])
			var start: Vector3 = course[4]
			var raff := _puppet(RAFF_SCENE, stage, start + (Vector3.ZERO if leads_raff else Vector3(-1.5, 0, 0)), PI * 0.5)
			var bud := _puppet(BUD_SCENE, stage, start + (Vector3(-1.5, 0, 0) if leads_raff else Vector3.ZERO), PI * 0.5)
			var leader: PlayableCharacter = raff if leads_raff else bud
			var follower: PlayableCharacter = bud if leads_raff else raff
			var result := await _run_course(leader, follower, course[2], course[3])
			_check(result["leader_ok"], "%s runs %s as a puppet" % [leader.display_name, course[0]])
			_check(not result["fell"] and float(result["behind"]) < 3.5, "%s follows %s over %s (fell: %s, %.1f m behind)" % [
					follower.display_name, leader.display_name, course[0], result["fell"], result["behind"]])
			await _clear(stage)
	return true


## A shuttle platform carries the leader over a 16 m gap no jump can cross.
## The follower waits at the edge for it to come back, rides it over and
## steps off, without falling or giving up and showing the "can't follow"
## hint.
func _test_follow_ferry() -> bool:
	for leads_raff: bool in [true, false]:
		var floors: Array[AABB] = [AABB(Vector3(-7, -1, -1.5), Vector3(7, 1, 3)), AABB(Vector3(16, -1, -1.5), Vector3(7, 1, 3))]
		var stage := _course(floors)
		var ferry := AnimatableBody3D.new()
		ferry.set_script(MOVING_SCRIPT)
		ferry.set("size", Vector3(3, 0.5, 3))
		ferry.set("offset", Vector3(12.8, 0, 0))
		ferry.set("period", 8.0)
		ferry.set("dwell", 1.5)
		ferry.position = Vector3(1.6, -0.25, 0)
		stage.add_child(ferry)
		var raff := _puppet(RAFF_SCENE, stage, Vector3(-3, 0, 0) if leads_raff else Vector3(-4.5, 0, 0), PI * 0.5)
		var bud := _puppet(BUD_SCENE, stage, Vector3(-4.5, 0, 0) if leads_raff else Vector3(-3, 0, 0), PI * 0.5)
		var leader: PlayableCharacter = raff if leads_raff else bud
		var follower: PlayableCharacter = bud if leads_raff else raff
		follower.puppet = false
		follower.set_player_controlled(false)
		follower.partner = leader
		leader.partner = follower
		await _wait(0.3)
		var lowest := 0.0
		var gave_up := false
		var stage_of_trip := 0
		var finish := Vector3(19, 0, 0)
		for frame in 60 * 40:
			await get_tree().physics_frame
			lowest = minf(lowest, follower.global_position.y)
			gave_up = gave_up or float(follower.get("_ai_wait")) > 0.0
			var ferry_x := ferry.global_position.x
			var goal := finish
			match stage_of_trip:
				0:
					# To the edge, then on board once the shuttle is in.
					goal = Vector3(-0.6, 0, 0)
					if absf(leader.global_position.x - goal.x) < 0.3 and ferry_x < 1.7:
						stage_of_trip = 1
				1, 2:
					goal = ferry.global_position
					if stage_of_trip == 1 and absf(leader.global_position.x - ferry_x) < 0.4:
						stage_of_trip = 2
					if stage_of_trip == 2 and ferry_x > 14.3:
						stage_of_trip = 3
			var flat := goal - leader.global_position
			flat.y = 0.0
			leader.puppet_move = flat.normalized() * clampf(flat.length() / 1.2, 0.0, 1.0) if flat.length() > 0.2 else Vector3.ZERO
			if stage_of_trip == 3 and follower.global_position.distance_to(leader.global_position) < 3.0 and follower.is_on_floor() and follower.global_position.x > 15.5:
				break
		var leader_over := leader.global_position.x > 16.0
		var follower_over := follower.global_position.x > 15.5 and follower.is_on_floor()
		_check(leader_over and follower_over and lowest > -1.0 and not gave_up, "%s follows %s onto a shuttle and over (leader over: %s, follower over: %s, fell: %s, gave up: %s)" % [
				follower.display_name, leader.display_name, leader_over, follower_over, lowest <= -1.0, gave_up])
		await _clear(stage)
	return true


## Counts a character's hits.
func _count_hits(c: PlayableCharacter) -> Array[int]:
	var hits: Array[int] = [0]
	c.hit_taken.connect(func(_from: Vector3) -> void:
		hits[0] += 1)
	return hits


func _test_hits() -> bool:
	var stage := _stage()
	var raff := _puppet(RAFF_SCENE, stage, Vector3.ZERO, 0.0)
	var bud := _puppet(BUD_SCENE, stage, Vector3(4, 0, 0), 0.0)
	# Neither puppet nor played: the partner following along.
	bud.puppet = false
	await _wait(0.3)
	var hits := _count_hits(raff)
	var took := raff.take_hit(Vector3(-1, 0, 0))
	await get_tree().physics_frame
	_check(took and raff.velocity.x > 3.0 and raff.velocity.y > 3.0, "a hit throws Raff back and up, away from what hit him")
	_check(not raff.take_hit(raff.global_position + Vector3.LEFT) and hits[0] == 1, "Raff can't be hit again straight after a hit")
	await _wait(PlayableCharacter.HIT_GRACE + 0.2)
	_check(raff.take_hit(raff.global_position + Vector3.LEFT), "once the stars clear Raff can be hit again")
	_check(not bud.take_hit(bud.global_position + Vector3.LEFT), "the partner following along can't be hit")
	await _clear(stage)
	return true


func _test_loose_gears() -> bool:
	var stage := _stage()
	var gear: Gear = GEAR_SCRIPT.new()
	gear.position = Vector3(0, 0.7, 0)
	stage.add_child(gear)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0, 3), PI)
	raff.puppet_move = Vector3.FORWARD
	await _wait(0.8)
	raff.puppet_move = Vector3.ZERO
	_check(gear.is_taken() and gear.is_inside_tree(), "a gear picked up stays in the level, hidden")
	var lost: Array[bool] = [false]
	var loose := LooseGear.new()
	loose.source = gear
	loose.velocity = Vector3(1, 6, 0)
	loose.lost.connect(func(src: Gear) -> void:
		lost[0] = true
		src.restore())
	stage.add_child(loose)
	loose.global_position = Vector3(-6, 1, 0)
	await _wait(LooseGear.LIFETIME + 0.4)
	_check(lost[0] and not gear.is_taken(), "a loose gear left too long goes back to where it was found")
	var back: Array[bool] = [false]
	var loose2 := LooseGear.new()
	loose2.source = gear
	loose2.regained.connect(func(_src: Gear) -> void:
		back[0] = true)
	stage.add_child(loose2)
	loose2.global_position = Vector3(4, 0.4, 0)
	await _wait(0.6)
	raff.place_at(Vector3(4, 0, 0))
	await _wait(0.3)
	_check(back[0], "a loose gear grabbed in time is regained")
	await _clear(stage)
	return true


func _test_checkpoint() -> bool:
	var stage := _stage()
	var lantern := Checkpoint.new()
	lantern.position = Vector3(5, 0, 0)
	stage.add_child(lantern)
	var raff := _puppet(RAFF_SCENE, stage, Vector3.ZERO, 0.0)
	raff.set_player_controlled(true)
	lantern.reached.connect(func(cp: Checkpoint, by: PlayableCharacter) -> void:
		by.checkpoint = cp.spot(0))
	await _wait(0.3)
	raff.global_position = Vector3(0, -20, 0)
	await _wait(0.3)
	_check(raff.global_position.distance_to(Vector3.ZERO) < 1.0, "with no lantern lit, a fall puts Raff back at the start")
	raff.puppet_move = Vector3.RIGHT
	await _wait(0.6)
	raff.puppet_move = Vector3.ZERO
	_check(lantern.is_lit, "walking up to a lantern lights it")
	raff.global_position = Vector3(8, -20, 0)
	await _wait(0.3)
	_check(raff.global_position.distance_to(lantern.spot(0)) < 1.0, "once it's lit, a fall puts Raff back at the lantern")
	await _clear(stage)
	return true


func _test_steam_vent() -> bool:
	var stage := _stage()
	var vent := SteamVent.new()
	stage.add_child(vent)
	var raff := _puppet(RAFF_SCENE, stage, Vector3.ZERO, 0.0)
	var bud := _puppet(BUD_SCENE, stage, Vector3(2, 0, 0), 0.0)
	var raff_hits := _count_hits(raff)
	var bud_hits := _count_hits(bud)
	await _wait(0.5)
	_check(raff_hits[0] == 0 and vent.state == SteamVent.State.IDLE, "Raff stands on a quiet steam vent unharmed")
	# Idle until 1.4 s, warning until 2.3 s, then the blast.
	await _wait(2.0)
	_check(raff_hits[0] == 1, "the vent's blast knocks Raff off it")
	_check(bud_hits[0] == 0, "the blast misses Bud standing beside the vent")
	await _clear(stage)
	return true


func _test_spark_coil() -> bool:
	var stage := _stage()
	var coil := SparkCoil.new()
	stage.add_child(coil)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(1.6, 0, 0), 0.0)
	var bud := _puppet(BUD_SCENE, stage, Vector3(-3.6, 0, 0), 0.0)
	var raff_hits := _count_hits(raff)
	var bud_hits := _count_hits(bud)
	await _wait(1.0)
	_check(raff_hits[0] == 0, "a spark coil between discharges is safe to stand by")
	# Charging from 2.3 s, discharging from 3.4 s.
	await _wait(2.7)
	_check(raff_hits[0] == 1, "the coil's discharge knocks Raff away inside its ring")
	_check(bud_hits[0] == 0, "the discharge doesn't reach Bud outside the ring")
	await _clear(stage)
	return true


func _test_gust() -> bool:
	var stage := _stage()
	var gust := StormGust.new()
	stage.add_child(gust)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(-3, 0, 0), 0.0)
	var bud := _puppet(BUD_SCENE, stage, Vector3(0, 0, 7), 0.0)
	# Calm until 2.8 s, a warning until 3.8 s, then the gust.
	await _wait(2.5)
	var calm := raff.global_position.x
	var bud_x := bud.global_position.x
	_check(absf(calm + 3.0) < 0.2, "the air is still between gusts")
	await _wait(2.4)
	_check(raff.global_position.x - calm > 1.5, "a gust carries Raff along with it (%.1f m)" % (raff.global_position.x - calm))
	_check(absf(bud.global_position.x - bud_x) < 0.2, "the gust doesn't reach past its edges")
	await _clear(stage)
	return true


func _test_windup() -> bool:
	var stage := _stage()
	var minion := Windup.new()
	minion.patrol = Vector3(6, 0, 0)
	minion.position = Vector3(-3, 0, 0)
	stage.add_child(minion)
	await _wait(0.5)
	_check(minion.global_position.x > -2.5, "a wind-up marches along its beat")
	var raff := _puppet(RAFF_SCENE, stage, Vector3(minion.global_position.x + 1.4, 0, 0), 0.0)
	var raff_hits := _count_hits(raff)
	await _wait(0.6)
	_check(raff_hits[0] == 1, "walking into Raff, a wind-up knocks him away")
	var bud := _puppet(BUD_SCENE, stage, Vector3(minion.global_position.x, 0, -4), 0.0) as Bud
	var bud_hits := _count_hits(bud)
	await get_tree().physics_frame
	bud.scan()
	await _wait(0.2)
	var held := minion.global_position
	bud.place_at(held + Vector3(0.2, 0, 0))
	await _wait(1.0)
	_check(minion.is_jammed() and minion.global_position.distance_to(held) < 0.05, "Bud's scan jams a wind-up and it stops")
	_check(bud_hits[0] == 0, "a jammed wind-up can't hurt anyone")
	bud.place_at(Vector3(0, 0, -6))
	await _wait(PlayableCharacter.HIT_GRACE)
	raff.place_at(minion.global_position + Vector3(-1.3, 0, 0))
	raff.set_facing(PI / 2.0)
	await _wait(0.2)
	raff.signature()
	await _wait(0.6)
	_check(not is_instance_valid(minion) or minion.is_scrapped, "Raff's punch scraps a wind-up")
	var second := Windup.new()
	second.patrol = Vector3(0, 0, 0.01)
	second.position = Vector3(3, 0, 4)
	stage.add_child(second)
	var slam: Array[String] = ["slam"]
	raff.apply_parts(slam)
	raff.place_at(Vector3(2.0, 0, 4))
	await _wait(0.3)
	raff.puppet_jump()
	await _wait(0.3)
	(raff as Raff).slam()
	await _wait(0.8)
	_check(not is_instance_valid(second) or second.is_scrapped, "Raff's slam scraps a wind-up he lands by")
	await _clear(stage)
	return true


## In the game scene, a hit knocks the last gears picked up loose, and a
## loose gear left alone goes back to its spot and off the count.
func _test_hit_in_game() -> bool:
	var saved := PlayerProfile.current_level
	var saved_progress: Dictionary = PlayerProfile.progress.duplicate(true)
	PlayerProfile.current_level = "sky"
	PlayerProfile.progress["sky"] = {"intro": true}
	var main: Node3D = load(MAIN_SCENE).instantiate()
	add_child(main)
	await _wait(0.4)
	var raff: PlayableCharacter = main.get("raff")
	var picked: Array[Gear] = []
	for node in get_tree().get_nodes_in_group("gears"):
		var g := node as Gear
		if not g.is_concealed() and picked.size() < 2:
			picked.append(g)
	for g in picked:
		g.call("_on_body_entered", raff)
	await _wait(0.2)
	_check(int(main.get("gears")) == 2, "Raff picks up two gears in Lantern Rock")
	raff.take_hit(raff.global_position + Vector3.LEFT)
	# Out of physics, so neither of them grabs a loose gear back.
	var bud: PlayableCharacter = main.get("bud")
	raff.process_mode = Node.PROCESS_MODE_DISABLED
	bud.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().physics_frame
	var loose := 0
	for child in main.get("level").get_children():
		if child is LooseGear:
			loose += 1
	_check(int(main.get("gears")) == 0 and loose == 2, "a hit knocks both gears loose")
	await _wait(LooseGear.LIFETIME + 0.5)
	_check(not picked[0].is_taken() and not picked[1].is_taken(), "gears left loose go back to where they were found")
	main.queue_free()
	get_tree().paused = false
	PlayerProfile.current_level = saved
	PlayerProfile.progress = saved_progress
	await get_tree().physics_frame
	return true


## Each part's level exists, and holds that part.
func _test_parts_have_levels() -> bool:
	for part in Parts.LIST:
		var level_id := String(part["level"])
		var i := Levels.index_of(level_id)
		var count := 0
		if Levels.is_available(i):
			var level: Node = (load(String(Levels.LIST[i]["scene"])) as PackedScene).instantiate()
			for node in level.find_children("*", "Area3D", true, false):
				if node is BudPart and (node as BudPart).part_id == part["id"]:
					count += 1
			level.free()
		_check(count == 1, "part '%s' is in level '%s'" % [part["id"], level_id])
	return true


func _test_level_loads(id: String) -> bool:
	var saved := PlayerProfile.current_level
	PlayerProfile.current_level = id
	var main: Node3D = load(MAIN_SCENE).instantiate()
	add_child(main)
	await _wait(0.3)
	var level: Node3D = main.get("level")
	var ok := level != null and level.get_node_or_null("RaffSpawn") != null and level.get_node_or_null("BudSpawn") != null
	var gears := get_tree().get_nodes_in_group("gears").size()
	_check(ok and gears > 0, "level '%s' loads with spawns and %d gears" % [id, gears])
	# Switches, sockets and parts name what they work by path, which a moved
	# node breaks. Checked on a fresh copy, since the game removes parts
	# already found.
	var copy: Node = (load(String(Levels.get_level(id)["scene"])) as PackedScene).instantiate()
	var dangling := 0
	for piece in copy.find_children("*", "", true, false):
		for prop: String in ["targets", "stops"]:
			if not prop in piece:
				continue
			var method := "activate" if prop == "targets" else "deactivate"
			for path: NodePath in piece.get(prop):
				var target := piece.get_node_or_null(path)
				if target == null or not target.has_method(method):
					dangling += 1
	copy.free()
	_check(dangling == 0, "every switch, socket and part in '%s' reaches what it works" % id)
	main.queue_free()
	get_tree().paused = false
	PlayerProfile.current_level = saved
	await get_tree().physics_frame
	return true


## Bud's lamp lights a dark room, its beam bounces off a mirror to a sensor,
## and Raff's punch turns the mirror.
func _test_lamp() -> bool:
	var stage := _stage()
	var dark := DarkArea.new()
	dark.size = Vector3(20, 6, 20)
	dark.position = Vector3(0, -0.5, 0)
	stage.add_child(dark)
	var block := Platform.new()
	block.size = Vector3(1, 1, 1)
	block.position = Vector3(-3, 0.5, -3)
	stage.add_child(block)
	var mirror := LampMirror.new()
	mirror.position = Vector3(0, 0, 4)
	mirror.rotation.y = 0.75 * PI
	stage.add_child(mirror)
	var sensor := LampSensor.new()
	sensor.position = Vector3(4, 0, 4)
	sensor.rotation.y = -PI / 2
	var target := _Target.new()
	stage.add_child(target)
	stage.add_child(sensor)
	sensor.targets = [sensor.get_path_to(target)]
	var bud := _puppet(BUD_SCENE, stage, Vector3.ZERO, 0.25) as Bud
	var none: Array[String] = []
	bud.apply_parts(none)
	await _wait(0.6)
	var darkened := false
	for node in block.find_children("*", "GeometryInstance3D", true, false):
		var m := (node as GeometryInstance3D).material_override as ShaderMaterial
		if m != null and float(m.get_shader_parameter("darkness")) > 0.5:
			darkened = true
	_check(darkened, "a dark area darkens the scenery inside it")
	_check(not bud.lamp_is_on() and target.hits == 0, "without his lamp, Bud throws no beam in the dark")
	var lamp: Array[String] = ["lamp"]
	bud.apply_parts(lamp)
	await _wait(1.0)
	var beam: LampBeam = bud.get("_beam")
	var light: OmniLight3D = bud.get("_lamp_light")
	_check(bud.lamp_is_on() and light.visible and beam.visible, "with his lamp back, Bud's screen lights the dark round him")
	_check(beam.points.size() == 3 and sensor.lit and target.hits == 1,
			"aimed roughly at a mirror, the beam bounces off it to a sensor, which lights (%d points)" % beam.points.size())
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0, 2.8), 0.0)
	await _wait(0.3)
	var before := mirror.rotation.y
	raff.signature()
	await _wait(0.6)
	_check(is_equal_approx(mirror.rotation.y, before - deg_to_rad(45.0)), "Raff's punch turns a mirror 45 degrees")
	_check(sensor.lit and target.hits == 1, "a latching sensor stays lit once the beam moves off it")
	bud.place_at(Vector3(0, 0, -12))
	await _wait(0.3)
	_check(not bud.lamp_is_on() and not beam.visible and not light.visible, "out of the dark, the lamp goes off")
	# A sensor that doesn't latch goes dark again when the beam leaves it.
	var loose := LampSensor.new()
	loose.latch = false
	loose.position = Vector3(-4, 0, 6)
	loose.rotation.y = PI
	var target2 := _Target.new()
	stage.add_child(target2)
	stage.add_child(loose)
	loose.targets = [loose.get_path_to(target2)]
	raff.place_at(Vector3(8, 0, -8))
	bud.place_at(Vector3(-4, 0, 1))
	bud.set_facing(0.0)
	await _wait(1.0)
	var on := loose.lit
	bud.set_facing(PI)
	await _wait(1.6)
	_check(on and not loose.lit and target2.hits == 1 and target2.offs == 1,
			"a sensor that doesn't latch lights while the beam is on it and goes off after")
	dark.darkness_after = 0.95
	dark.deactivate()
	await _wait(DarkArea.FADE_TIME + 0.5)
	_check(is_equal_approx(dark.current_darkness(), 0.95), "turning the lights out fades a dark area to its new darkness")
	await _clear(stage)
	return true


## A fold panel on an AnimatableBody3D, as the levels use them, not yet
## added to the tree.
func _fold_panel(size: Vector3, pos: Vector3) -> FoldPanel:
	# Held as an Object first: AnimatableBody3D and Platform's StaticBody3D
	# don't cast to each other statically, though the script attaches fine.
	var body: Object = AnimatableBody3D.new()
	body.set_script(FOLD_SCRIPT)
	var panel := body as FoldPanel
	panel.size = size
	panel.finish = Platform.Finish.PAINTED
	panel.position = pos
	return panel


## Fold panels fold on a switch and on a timer, carry or drop whoever is on
## them, and reflect the beam only standing up.
func _test_fold_panel() -> bool:
	var stage := _stage()
	var bridge := _fold_panel(Vector3(3, 0.3, 4), Vector3(-5, 2.0, 0))
	bridge.start_folded = true
	bridge.mirror = true
	stage.add_child(bridge)
	await _wait(0.2)
	_check(is_equal_approx(bridge.current_angle(), 90.0) and bridge.is_reflecting(), "a panel that starts folded stands up, and its mirror reflects")
	var n := bridge.mirror_normal()
	_check(n.distance_to(Vector3(0, 0, 1)) < 0.01, "a standing panel's mirror faces +Z")
	bridge.activate()
	await _wait(bridge.fold_time + 0.2)
	_check(is_equal_approx(bridge.current_angle(), 0.0) and not bridge.is_reflecting(), "activated, it folds down flat and stops reflecting")
	# A trapdoor: Raff stands on it and drops when it falls away.
	var trap := _fold_panel(Vector3(3, 0.3, 3), Vector3(4, 3.0, 0))
	trap.fold_angle = -90.0
	stage.add_child(trap)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(4, 3.4, 0), 0.0)
	await _wait(0.6)
	var stood := raff.is_on_floor() and raff.global_position.y > 2.9
	trap.activate()
	await _wait(1.2)
	_check(stood and raff.global_position.y < 0.5, "a trapdoor drops whoever is standing on it")
	var cycler := _fold_panel(Vector3(2, 0.3, 2), Vector3(0, 0.15, -6))
	cycler.cycle = 1.5
	cycler.folded_time = 0.6
	stage.add_child(cycler)
	var folded_at_some_point := false
	var back_flat := false
	for frame in int(2.4 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if cycler.current_angle() > 80.0:
			folded_at_some_point = true
		elif folded_at_some_point and cycler.current_angle() < 1.0:
			back_flat = true
	_check(folded_at_some_point and back_flat, "a panel on a timer folds and unfolds by itself")
	await _clear(stage)
	return true


## Bud's bark breaks glass and rings bells, needs his speaker, and doesn't
## go through walls. Raff's punch doesn't break glass.
func _test_bark() -> bool:
	var stage := _stage()
	var pane := GlassPane.new()
	pane.position = Vector3(0, 0, 5)
	var target := _Target.new()
	stage.add_child(target)
	stage.add_child(pane)
	pane.targets = [pane.get_path_to(target)]
	var bell := ShowBell.new()
	bell.position = Vector3(5, 5, 3)
	var target2 := _Target.new()
	stage.add_child(target2)
	stage.add_child(bell)
	bell.targets = [bell.get_path_to(target2)]
	# Out of range of the first bark, from the origin.
	var walled := GlassPane.new()
	walled.position = Vector3(-9, 0, -7)
	stage.add_child(walled)
	var wall := Platform.new()
	wall.size = Vector3(3, 3, 0.4)
	wall.position = Vector3(-9, 1.5, -4.5)
	stage.add_child(wall)
	var bud := _puppet(BUD_SCENE, stage, Vector3(0, 0, 0), 0.0) as Bud
	var none: Array[String] = []
	bud.apply_parts(none)
	await _wait(0.4)
	bud.scan()
	await _wait(0.3)
	_check(not pane.broken and not bell.rung, "without his speaker, Bud's scan breaks nothing")
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0, 3.6), 0.0)
	await _wait(0.3)
	raff.signature()
	await _wait(0.5)
	_check(not pane.broken, "Raff's punch doesn't break the glass")
	raff.place_at(Vector3(8, 0, -8))
	var speaker: Array[String] = ["speaker"]
	bud.apply_parts(speaker)
	bud.set("_scan_cooldown", 0.0)
	bud.scan()
	await _wait(0.3)
	_check(pane.broken and target.hits == 1, "Bud's bark breaks glass five metres off, and the pane works its targets")
	_check(bell.rung and target2.hits == 1, "Bud's bark rings a bell hung out of reach")
	bud.place_at(Vector3(-9, 0, -2))
	await _wait(0.3)
	bud.set("_scan_cooldown", 0.0)
	bud.scan()
	await _wait(0.3)
	_check(not walled.broken, "a bark doesn't break glass behind a wall")
	await _clear(stage)
	return true


## Bud's magnet pulls an iron cart along its rail and stops it short of him.
func _test_magnet() -> bool:
	var stage := _stage()
	var body: Object = AnimatableBody3D.new()
	body.set_script(MAGNET_SCRIPT)
	var cart := body as MagnetCart
	cart.size = Vector3(2, 0.5, 2)
	cart.finish = Platform.Finish.IRON
	cart.rail = Vector3(0, 0, -7)
	cart.position = Vector3(0, 0.25, 9)
	stage.add_child(cart)
	var bud := _puppet(BUD_SCENE, stage, Vector3.ZERO, 0.0) as Bud
	bud.puppet = false
	bud.set_player_controlled(true)
	var none: Array[String] = []
	bud.apply_parts(none)
	await _wait(0.4)
	await _hold_ability(bud, 1.0)
	_check(is_equal_approx(cart.along, 0.0), "without his magnet, holding the button doesn't move the cart")
	var magnet: Array[String] = ["magnet"]
	bud.apply_parts(magnet)
	_check(bud.current_ability_label() == "PULL", "facing a cart in reach, Bud's ability reads PULL")
	bud.set("_scan_cooldown", 0.0)
	await _hold_ability(bud, 0.08)
	_check(float(bud.get("_scan_cooldown")) > 0.0 and cart.along < 0.05, "a tap still scans")
	await _hold_ability(bud, 3.5)
	var gap := Vector2(cart.global_position.x, cart.global_position.z).distance_to(Vector2(bud.global_position.x, bud.global_position.z))
	_check(cart.along > 0.5 and gap > 1.4 and gap < 2.6,
			"held, the magnet pulls the cart along its rail and stops it short of Bud (%.2f m off)" % gap)
	var left := cart.along
	await _wait(1.0)
	_check(is_equal_approx(cart.along, left), "let go, the cart stays where it was left")
	bud.set_player_controlled(false)
	await _clear(stage)
	return true


## With the clamp Raff lifts Bud overhead and throws him higher than Bud's
## spring goes.
func _test_throw() -> bool:
	var stage := _stage()
	var raff := _puppet(RAFF_SCENE, stage, Vector3.ZERO, 0.0) as Raff
	var bud := _puppet(BUD_SCENE, stage, Vector3(0, 0, 1.2), 0.0) as Bud
	raff.partner = bud
	bud.partner = raff
	var none: Array[String] = []
	raff.apply_parts(none)
	bud.apply_parts(none)
	await _wait(0.5)
	raff.use_ability()
	await _wait(0.3)
	_check(not raff.is_carrying(), "without the clamp, Raff punches instead of lifting Bud")
	var clamp: Array[String] = ["clamp"]
	raff.apply_parts(clamp)
	await _wait(0.6)
	_check(raff.current_ability_label() == "LIFT", "with the clamp and Bud beside him, Raff's ability reads LIFT")
	raff.use_ability()
	await _wait(0.4)
	_check(raff.is_carrying() and bud.carried_by == raff and bud.global_position.distance_to(raff.carry_point()) < 0.1,
			"Raff lifts Bud over his head")
	raff.puppet_move = Vector3(1, 0, 0)
	await _wait(0.5)
	var carried := bud.global_position.distance_to(raff.carry_point()) < 0.3
	raff.puppet_move = Vector3.ZERO
	await _wait(0.3)
	_check(carried and bud.global_position.distance_to(raff.carry_point()) < 0.1 and raff.current_ability_label() == "THROW",
			"Bud goes where Raff carries him")
	var thrown := [false]
	raff.threw_partner.connect(func() -> void: thrown[0] = true)
	raff.set_facing(0.0)
	await _wait(0.2)
	var start := bud.global_position
	raff.use_ability()
	var rise := await _max_rise(bud, 0.0, 1.0)
	await _wait(1.0)
	var travel := Vector2(bud.global_position.x - start.x, bud.global_position.z - start.z).length()
	_check(thrown[0] and not raff.is_carrying() and bud.carried_by == null, "pressed again, Raff throws Bud")
	_check(rise > 4.6 and rise < 6.0, "a throw takes Bud higher than his spring does (%.2f m)" % rise)
	_check(travel > 4.0 and bud.is_on_floor(), "Bud lands well clear of where he was thrown from (%.2f m)" % travel)
	await _clear(stage)
	return true


## A pop-up ghost knocks back whoever is over it when it springs up, and
## Raff's punch lays it flat.
func _test_ghost() -> bool:
	var stage := _stage()
	var ghost := PopupGhost.new()
	ghost.period = 2.0
	ghost.up_time = 1.0
	stage.add_child(ghost)
	var raff := _puppet(RAFF_SCENE, stage, Vector3(0, 0, 0.3), PI)
	var hits := _count_hits(raff)
	await _wait(2.2)
	_check(hits[0] >= 1, "a ghost springing up knocks back whoever is over it")
	raff.place_at(Vector3(0, 0, 1.25))
	raff.set_facing(PI)
	await _wait(PlayableCharacter.HIT_GRACE)
	# Punch just as it comes up, so it can't drop on its own first.
	while ghost.up:
		await get_tree().physics_frame
	while not ghost.up:
		await get_tree().physics_frame
	raff.place_at(Vector3(0, 0, 1.25))
	raff.signature()
	await _wait(0.4)
	_check(not ghost.up, "Raff's punch lays a ghost flat")
	await _wait(2.0)
	_check(not ghost.up, "a flattened ghost stays down a while")
	await _clear(stage)
	return true


## Gondolas on the big wheel stay level and carry their riders round.
func _test_wheel() -> bool:
	var stage := _stage()
	var wheel := BigWheel.new()
	wheel.radius = 4.0
	wheel.gondolas = 4
	wheel.period = 12.0
	wheel.ground_depth = 6.0
	wheel.position = Vector3(0, 6, 0)
	stage.add_child(wheel)
	await get_tree().physics_frame
	var raff := _puppet(RAFF_SCENE, stage, wheel.gondola_top(0) + Vector3.UP * 0.3, 0.0)
	await _wait(0.4)
	var low := raff.global_position.y
	await _wait(2.6)
	var car: Node3D = wheel.get("_cars")[0]
	_check(raff.global_position.y > low + 3.0 and raff.is_on_floor(), "a gondola carries its rider up (%.2f m)" % (raff.global_position.y - low))
	_check(car.global_basis.is_equal_approx(wheel.global_basis), "gondolas stay level as the wheel turns")
	wheel.deactivate()
	await _wait(BigWheel.STOP_TIME + 0.3)
	var held := car.global_position
	await _wait(0.5)
	_check(car.global_position.distance_to(held) < 0.01 and not wheel.is_turning(), "a stopped wheel stays stopped")
	await _clear(stage)
	return true


## Counts activate() and deactivate() calls.
## A copy of a level's scene added to the test, with the named nodes taken
## out (a part, so a walkthrough can't pick it up and save the profile, or
## the hazards, so nothing knocks a puppet off its spot).
func _level_copy(id: String, remove: Array[String]) -> Node3D:
	var level: Node3D = (load(String(Levels.get_level(id)["scene"])) as PackedScene).instantiate()
	for path in remove:
		var n := level.get_node_or_null(path)
		if n != null:
			n.free()
	add_child(level)
	return level


## Raff punches twice, as a player turning a mirror two steps would.
func _punch_twice(raff: PlayableCharacter) -> void:
	for i in 2:
		raff.signature()
		await _wait(0.75)


## The Hall of Mirrors' puzzles in the level itself: Bud's lamp on the foyer
## eye, Raff turning the alcove mirrors, the beam off the folded-up bridge, and
## the ramp to the balcony.
func _test_mirrors_level() -> bool:
	var remove: Array[String] = ["Pieces/Lamp", "Hazards"]
	var level := _level_copy("mirrors", remove)
	var bud := _puppet(BUD_SCENE, level, Vector3(4.2, 0.05, -8), PI) as Bud
	var bud_parts: Array[String] = ["jets", "plug", "spring", "lamp"]
	bud.apply_parts(bud_parts)
	var raff := _puppet(RAFF_SCENE, level, Vector3(-6, 0.05, -8), 0.0)
	var raff_parts: Array[String] = ["slam"]
	raff.apply_parts(raff_parts)
	await _wait(1.2)
	_check(bud.lamp_is_on() and bool(level.get_node("Pieces/Gate1").get("_open")),
			"mirrors: Bud's lamp on the foyer eye opens the gate")
	# Gallery.
	var eye2: LampSensor = level.get_node("Pieces/Eye2")
	bud.place_at(Vector3(4.0, 0.05, -20))
	bud.set_facing(PI)
	raff.place_at(Vector3(4.0, 0.05, -24.6))
	raff.set_facing(PI)
	await _wait(0.8)
	var unlit := not eye2.lit
	await _punch_twice(raff)
	await _wait(0.8)
	_check(unlit and eye2.lit and bool(level.get_node("Pieces/Gate2").get("_open")),
			"mirrors: two punches turn the alcove mirror and the beam reaches the gallery eye")
	# Fold room.
	var bridge: FoldPanel = level.get_node("Pieces/Bridge")
	var eye3: LampSensor = level.get_node("Pieces/Eye3")
	raff.place_at(Vector3(6, 0.05, -33))
	bud.place_at(Vector3(-7.3, 0.05, -35.5))
	bud.set_facing(atan2(3.3, -10.55))
	await _wait(0.8)
	_check(eye3.lit, "mirrors: the beam bounces off the folded-up bridge onto the eye at the edge")
	await _wait(1.8)
	_check(is_equal_approx(bridge.current_angle(), 0.0), "mirrors: the bridge folds down across the gap")
	raff.place_at(Vector3(-4, 0.05, -36))
	raff.set_facing(PI)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(2.0)
	raff.puppet_move = Vector3.ZERO
	_check(raff.global_position.z < -47.0 and raff.global_position.y > -0.5,
			"mirrors: Raff walks across the bridge (z %.1f)" % raff.global_position.z)
	# Stage.
	var eye4: LampSensor = level.get_node("Pieces/Eye4")
	var ramp: FoldPanel = level.get_node("Pieces/Ramp")
	bud.place_at(Vector3(4.1, 0.05, -55))
	bud.set_facing(PI)
	raff.place_at(Vector3(4.1, 0.05, -59.2))
	raff.set_facing(PI)
	await _wait(0.5)
	await _punch_twice(raff)
	raff.place_at(Vector3(-3.1, 0.05, -59.2))
	raff.set_facing(PI)
	await _wait(0.3)
	var still_unlit := not eye4.lit
	await _punch_twice(raff)
	await _wait(0.8)
	_check(still_unlit and eye4.lit,
			"mirrors: turning both alcove mirrors sends the beam along the slit to the last eye")
	await _wait(2.0)
	_check(is_equal_approx(ramp.current_angle(), -32.5), "mirrors: the ramp folds down to the balcony")
	raff.place_at(Vector3(-7.0, 0.05, -52.0))
	raff.set_facing(PI)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(2.6)
	raff.puppet_move = Vector3.ZERO
	_check(raff.global_position.y > 4.0, "mirrors: Raff walks up the ramp onto the balcony (y %.2f)" % raff.global_position.y)
	level.queue_free()
	await get_tree().physics_frame
	return true


## How far each character gets across a gap, measured from the edge to where
## his feet come back down through the edge's height, by the longest way he
## has: Raff running off the edge, jumping at the end of his coyote time and
## leaving the air jump until he's back down to the edge's height; Bud the
## same way with his hover held; and Bud's full spring from a standing start
## at the edge, steered out over the gap, hovering after it. The levels size
## their gaps from these, so a change to a jump shows up here.
func _test_reach() -> bool:
	var raff := await _leap("raff")
	var bud := await _leap("bud")
	var spring := await _leap("spring")
	print("      reach: Raff %.2f m, Bud jump and hover %.2f m, Bud spring and hover %.2f m" % [raff, bud, spring])
	_check(raff > 6.0 and raff < 9.7, "Raff's longest double jump (%.2f m) falls short of the Hall of Mirrors' 10.2 m chasm" % raff)
	_check(bud > raff + 2.0 and bud < 15.5, "Bud's jump and hover (%.2f m) falls short of the Ghost Train's 16 m ride gap" % bud)
	_check(spring > bud, "Bud's full spring and hover (%.2f m) goes further than his jump and hover" % spring)
	return true


## One leap off a ledge whose edge is at x = 0 (see _test_reach()).
func _leap(how: String) -> float:
	var floors: Array[AABB] = [AABB(Vector3(-14, -1, -2), Vector3(14, 1, 4))]
	var stage := _course(floors)
	var scene := RAFF_SCENE if how == "raff" else BUD_SCENE
	var start := Vector3(-0.35, 0.05, 0) if how == "spring" else Vector3(-12, 0.05, 0)
	var c := _puppet(scene, stage, start, PI * 0.5)
	var parts: Array[String] = []
	if how != "raff":
		parts.assign(["jets", "spring"])
	c.apply_parts(parts)
	await _wait(0.4)
	c.puppet_jump_held = true
	c.puppet_move = Vector3(1, 0, 0)
	if how == "spring":
		(c as Bud).spring_jump(1.0)
	else:
		# Run off the edge and jump as the coyote time runs out. The press
		# lands on the next frame, so leave it a frame or two in hand.
		var frames := 0
		while frames < 300 and (c.is_on_floor() or float(c.get("_coyote")) > 2.5 / Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			frames += 1
		c.puppet_jump()
	var air_jumped := how != "raff"
	var farthest := 0.0
	for frame in 240:
		await get_tree().physics_frame
		var p := c.global_position
		if not air_jumped and c.velocity.y < 0.0 and p.y < 0.1:
			c.puppet_jump()
			air_jumped = true
		if p.y >= 0.0:
			farthest = maxf(farthest, p.x)
		elif air_jumped and c.velocity.y < 0.0:
			break
	c.puppet_move = Vector3.ZERO
	await _clear(stage)
	return farthest


## The Ghost Train's puzzles in the level itself: Raff's slam starts the
## ride car, which carries him over the drop with its ghost out of reach,
## Bud springs onto the organ loft and takes the speaker, which lays the
## organ ghosts flat, then his bark breaks the glass door, the glass round
## the bell and rings the bell, which brings the attic ladder down.
func _test_ghost_train_level() -> bool:
	var remove: Array[String] = ["Hazards"]
	var level := _level_copy("ghost_train", remove)
	var car: Node3D = level.get_node("Pieces/Car")
	var raff := _puppet(RAFF_SCENE, level, Vector3(-3, 0.05, -24), PI) as Raff
	var raff_parts: Array[String] = ["slam"]
	raff.apply_parts(raff_parts)
	var bud := _puppet(BUD_SCENE, level, Vector3(3, 0.05, -24), PI) as Bud
	var bud_parts: Array[String] = ["jets", "plug", "spring", "lamp"]
	bud.apply_parts(bud_parts)
	await _wait(0.6)
	var idle := not bool(car.get("active"))
	raff.puppet_jump()
	await _wait(0.3)
	raff.slam()
	await _wait(0.4)
	_check(idle and bool(car.get("active")), "ghost train: Raff's slam on the start plate sets the ride car going")
	# The car's ghost catches the front half of the car and not the back.
	var ghost: PopupGhost = level.get_node("Pieces/Car/CarGhost")
	var front: Vector3 = car.global_transform * Vector3(0, 0.25, -1.2)
	var back: Vector3 = car.global_transform * Vector3(0, 0.25, 0.8)
	_check(bool(ghost.call("_catches", front)) and not bool(ghost.call("_catches", back)),
			"ghost train: the car's ghost reaches the front of the car and not the back")
	raff.place_at(back)
	var frames := 0
	while car.global_position.z > -40.3 and frames < 600:
		await get_tree().physics_frame
		frames += 1
	var rode := raff.global_position.y > -0.5 and raff.global_position.z < -38.0
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(0.8)
	raff.puppet_move = Vector3.ZERO
	_check(rode and raff.global_position.z < -42.5 and raff.global_position.y > -0.5,
			"ghost train: the car carries Raff under the arch and he steps off at the far side (z %.1f)" % raff.global_position.z)
	# Organ loft.
	var organ: Array[PopupGhost] = []
	for i in 3:
		organ.append(level.get_node("Pieces/OrganGhost%d" % (i + 1)) as PopupGhost)
	# A full wind, as _test_spring() measures it from the ability button.
	bud.place_at(Vector3(-1.6, 0.05, -55.0))
	bud.set_facing(-PI * 0.5)
	await _wait(0.6)
	bud.bounce(Bud.SPRING_MAX)
	bud.puppet_move = Vector3(-1, 0, 0)
	await _wait(0.5)
	bud.puppet_move = Vector3.ZERO
	await _wait(1.0)
	_check(bud.global_position.y > 3.2, "ghost train: Bud springs onto the organ loft (y %.2f)" % bud.global_position.y)
	bud.puppet_move = Vector3(-1, 0, 0)
	await _wait(0.4)
	bud.puppet_move = Vector3.ZERO
	await _wait(0.4)
	var flat := true
	for g in organ:
		flat = flat and not g.up and float(g.get("_ko")) == INF
	_check(not is_instance_valid(level.get_node_or_null("Pieces/Speaker")) or not (level.get_node("Pieces/Speaker") as Node).is_in_group("bud_parts"),
			"ghost train: Bud takes the speaker off the organ")
	_check(flat, "ghost train: taking the speaker lays the organ ghosts flat for good")
	bud_parts.append("speaker")
	bud.apply_parts(bud_parts)
	# The glass door.
	var door: GlassPane = level.get_node("Pieces/GlassDoor")
	bud.place_at(Vector3(3.0, 0.05, -58.0))
	bud.set_facing(PI)
	await _wait(0.6)
	bud.scan()
	await _wait(0.4)
	_check(door.broken, "ghost train: Bud's bark breaks the glass door")
	# The bell, behind glass over the hall.
	var bell: ShowBell = level.get_node("Pieces/Bell")
	var case_glass: GlassPane = level.get_node("Pieces/BellGlass")
	var ladder: FoldPanel = level.get_node("Pieces/Ladder")
	bud.place_at(Vector3(2.5, 0.05, -74.0))
	await _wait(1.2)
	bud.scan()
	await _wait(0.4)
	_check(case_glass.broken and not bell.rung, "ghost train: one bark breaks the bell's glass and doesn't reach the bell")
	await _wait(1.2)
	bud.scan()
	await _wait(2.0)
	_check(bell.rung and is_equal_approx(ladder.current_angle(), -32.5),
			"ghost train: a second bark rings the bell and the attic ladder folds down")
	raff.place_at(Vector3(-3.5, 0.05, -70.0))
	raff.set_facing(PI)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(2.2)
	raff.puppet_move = Vector3.ZERO
	_check(raff.global_position.y > 4.0, "ghost train: Raff walks up the ladder into the attic (y %.2f)" % raff.global_position.y)
	level.queue_free()
	await get_tree().physics_frame
	return true


## The Big Wheel in the level itself: a gondola carries Raff up to the deck,
## where he takes the clamp and throws Bud up to the drive tower; Bud's plug
## runs the lift that brings Raff up, taking the magnet stops the wheel, and
## Bud pulls the iron cart over the gap with Raff on it.
func _test_big_wheel_level() -> bool:
	var remove: Array[String] = ["Hazards"]
	var level := _level_copy("big_wheel", remove)
	var wheel: BigWheel = level.get_node("Pieces/Wheel")
	var raff := _puppet(RAFF_SCENE, level, Vector3(0, 0.05, -14), PI) as Raff
	var bud := _puppet(BUD_SCENE, level, Vector3(1.5, 0.05, -14), PI) as Bud
	raff.partner = bud
	bud.partner = raff
	var raff_parts: Array[String] = ["slam"]
	raff.apply_parts(raff_parts)
	var bud_parts: Array[String] = ["jets", "plug", "spring", "lamp", "speaker"]
	bud.apply_parts(bud_parts)
	await _wait(0.4)
	# The gondola about to reach the top, on the side that goes up.
	var car := -1
	for i in wheel.gondolas:
		var hp := wheel.hang_point(i)
		var a := atan2(hp.y, hp.x)
		if a > PI * 0.5 - 1.2 and a < PI * 0.5 - 0.3:
			car = i
	raff.place_at(wheel.gondola_top(car) + Vector3(0, 0.05, 0.3))
	var frames := 0
	while frames < 900:
		var hp := wheel.hang_point(car)
		if atan2(hp.y, hp.x) > PI * 0.5 - 0.03:
			break
		await get_tree().physics_frame
		frames += 1
	var rode := raff.global_position.y > 13.5
	raff.puppet_move = Vector3(0, 0, 1)
	await _wait(0.5)
	raff.puppet_move = Vector3.ZERO
	await _wait(0.3)
	_check(rode and raff.is_on_floor() and absf(raff.global_position.y - 14.0) < 0.1 and raff.global_position.z > -20.5,
			"big wheel: a gondola carries Raff up and he steps off onto the deck (y %.2f)" % raff.global_position.y)
	var clamp: Node3D = level.get_node("Pieces/Clamp")
	raff.place_at(clamp.global_position + Vector3(0, -0.4, 0))
	await _wait(0.4)
	_check(not clamp.is_in_group("bud_parts"), "big wheel: Raff takes the clamp on the deck")
	raff_parts.append("clamp")
	raff.apply_parts(raff_parts)
	# The throw up to the drive tower.
	raff.place_at(Vector3(6.4, 14.05, -18))
	raff.set_facing(PI * 0.5)
	bud.place_at(Vector3(6.4, 14.05, -16.9))
	await _wait(0.5)
	raff.use_ability()
	await _wait(0.4)
	var lifted := raff.is_carrying()
	raff.set_facing(PI * 0.5)
	await _wait(0.2)
	raff.use_ability()
	await _wait(2.0)
	_check(lifted and bud.is_on_floor() and bud.global_position.y > 18.3 and bud.global_position.x > 11.0,
			"big wheel: Raff throws Bud up onto the drive tower (%.1f, %.2f)" % [bud.global_position.x, bud.global_position.y])
	# The socket runs the lift.
	var lift: Node3D = level.get_node("Pieces/Lift")
	var socket: PowerSocket = level.get_node("Pieces/LiftSocket")
	bud.place_at(socket.plug_point() + socket.outward() * 0.8 + Vector3(0, -socket.plug_point().y + 18.45, 0))
	await _wait(0.5)
	bud.use_ability()
	await _wait(0.4)
	_check(bud.is_plugged_in() and bool(lift.get("active")), "big wheel: Bud plugs in on the tower and the lift runs")
	raff.place_at(Vector3(9.5, 14.05, -18))
	frames = 0
	while frames < 600 and lift.global_position.y < 18.0:
		await get_tree().physics_frame
		frames += 1
	raff.puppet_move = Vector3(1, 0, 0)
	await _wait(0.6)
	raff.puppet_move = Vector3.ZERO
	await _wait(0.3)
	_check(raff.global_position.y > 18.3 and raff.global_position.x > 11.0,
			"big wheel: the lift brings Raff up to the tower (%.1f, %.2f)" % [raff.global_position.x, raff.global_position.y])
	bud.unplug()
	# The magnet stops the wheel.
	var magnet: Node3D = level.get_node("Pieces/Magnet")
	bud.place_at(magnet.global_position + Vector3(0, -0.5, 0))
	await _wait(0.4)
	_check(not magnet.is_in_group("bud_parts"), "big wheel: Bud takes the magnet from the motor house")
	await _wait(BigWheel.STOP_TIME + 0.5)
	_check(not wheel.is_turning(), "big wheel: taking the magnet stops the wheel")
	bud_parts.append("magnet")
	bud.apply_parts(bud_parts)
	# The cart over the gap.
	var cart: MagnetCart = level.get_node("Pieces/Cart")
	raff.place_at(Vector3(19.0, 18.45, -17.5))
	raff.set_facing(PI * 0.5)
	bud.place_at(Vector3(28.0, 21.05, -17.5))
	bud.set_facing(-PI * 0.5)
	await _wait(0.6)
	bud.puppet = false
	bud.set_player_controlled(true)
	await _hold_ability(bud, 3.5)
	bud.set_player_controlled(false)
	bud.puppet = true
	_check(cart.along > 0.97 and raff.global_position.x > 24.0 and raff.global_position.y > 18.3,
			"big wheel: Bud pulls the cart over the gap with Raff on it (along %.2f, Raff at x %.1f)" % [cart.along, raff.global_position.x])
	raff.puppet_jump_held = true
	raff.puppet_move = Vector3(1, 0, 0)
	raff.puppet_jump()
	await _wait(0.35)
	raff.puppet_jump()
	await _wait(1.0)
	raff.puppet_move = Vector3.ZERO
	raff.puppet_jump_held = false
	await _wait(0.3)
	_check(raff.global_position.y > 20.9 and raff.global_position.x > 27.4,
			"big wheel: from the cart Raff jumps up onto the exit ledge (%.1f, %.2f)" % [raff.global_position.x, raff.global_position.y])
	var booth: Node = level.get_node("Pieces/BoothGate")
	var shut := not bool(booth.get("_open"))
	raff.place_at(Vector3(28.7, 21.05, -15.3))
	await _wait(0.4)
	raff.puppet_jump()
	await _wait(0.3)
	raff.slam()
	await _wait(1.0)
	_check(shut and bool(booth.get("_open")), "big wheel: Raff's slam on the plate opens the ticket booth round the flag")
	level.queue_free()
	await get_tree().physics_frame
	return true


## The Rigging in the level itself: Bud's bark rings the bell that brings the
## bridge down, he springs onto the ledge and pulls the cart up its rail with
## Raff on it, Raff turns the mirror in the dark gasbag so the lamp lights the
## eye, and the last gate takes Raff's slam and Bud on the paw plate he was
## thrown up to.
func _test_rigging_level() -> bool:
	var remove: Array[String] = ["Hazards"]
	var level := _level_copy("rigging", remove)
	var raff := _puppet(RAFF_SCENE, level, Vector3(-1.5, 0.05, -24), PI) as Raff
	var bud := _puppet(BUD_SCENE, level, Vector3(0, 0.05, -25), PI) as Bud
	raff.partner = bud
	bud.partner = raff
	var raff_parts: Array[String] = ["slam", "clamp"]
	raff.apply_parts(raff_parts)
	var bud_parts: Array[String] = ["jets", "plug", "spring", "lamp", "speaker", "magnet"]
	bud.apply_parts(bud_parts)
	await _wait(0.6)
	var bridge: FoldPanel = level.get_node("Pieces/Bridge")
	bud.scan()
	await _wait(1.8)
	_check(bool((level.get_node("Pieces/Bell") as ShowBell).rung) and is_equal_approx(bridge.current_angle(), 0.0),
			"rigging: Bud's bark rings the bell on the mast and the bridge folds down")
	raff.place_at(Vector3(0, 0.05, -26))
	raff.set_facing(PI)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(2.2)
	raff.puppet_move = Vector3.ZERO
	_check(raff.global_position.z < -38.5 and raff.global_position.y > -0.5,
			"rigging: Raff walks over the bridge (z %.1f)" % raff.global_position.z)
	# The ledge and the cart.
	bud.place_at(Vector3(-3, 0.05, -48.8))
	bud.set_facing(PI)
	await _wait(0.5)
	bud.bounce(Bud.SPRING_MAX)
	bud.puppet_move = Vector3(0, 0, -1)
	await _wait(0.5)
	bud.puppet_move = Vector3.ZERO
	await _wait(1.0)
	_check(bud.global_position.y > 3.3, "rigging: Bud springs onto the ledge (y %.2f)" % bud.global_position.y)
	var cart: MagnetCart = level.get_node("Pieces/Cart")
	raff.place_at(Vector3(0, 0.7, -42.5))
	bud.place_at(Vector3(0, 3.45, -50.6))
	bud.set_facing(0.0)
	await _wait(0.6)
	bud.puppet = false
	bud.set_player_controlled(true)
	await _hold_ability(bud, 3.0)
	bud.set_player_controlled(false)
	bud.puppet = true
	var carried := cart.along > 0.97 and raff.global_position.y > 3.3
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(0.6)
	raff.puppet_move = Vector3.ZERO
	await _wait(0.3)
	_check(carried and raff.global_position.z < -50.2 and raff.global_position.y > 3.3,
			"rigging: Bud pulls the cart up its rail and Raff steps off onto the ledge (along %.2f)" % cart.along)
	# The dark gasbag.
	var eye: LampSensor = level.get_node("Pieces/Eye")
	bud.place_at(Vector3(1.0, 3.45, -63.0))
	bud.set_facing(PI)
	raff.place_at(Vector3(1.0, 3.45, -66.1))
	raff.set_facing(PI)
	await _wait(0.8)
	var dark := bud.lamp_is_on() and not eye.lit
	await _punch_twice(raff)
	await _wait(0.8)
	_check(dark and eye.lit and bool(level.get_node("Pieces/BagGate").get("_open")),
			"rigging: two punches turn the mirror and the lamp lights the eye in its box")
	# The top: a slam and a paw.
	var top_gate: Node = level.get_node("Pieces/TopGate")
	raff.place_at(Vector3(-3, 3.45, -80))
	await _wait(0.5)
	raff.puppet_jump()
	await _wait(0.3)
	raff.slam()
	await _wait(0.8)
	var one := not bool(top_gate.get("_open"))
	raff.place_at(Vector3(0, 3.45, -82.5))
	raff.set_facing(PI)
	bud.place_at(Vector3(0, 3.45, -83.7))
	await _wait(0.5)
	raff.use_ability()
	await _wait(0.4)
	var lifted := raff.is_carrying()
	raff.set_facing(PI)
	await _wait(0.2)
	raff.use_ability()
	await _wait(2.0)
	_check(lifted and bud.is_on_floor() and bud.global_position.y > 7.7,
			"rigging: Raff throws Bud up onto the ledge at the back (y %.2f)" % bud.global_position.y)
	bud.puppet = false
	bud.set_player_controlled(true)
	bud.place_at(Vector3(0, 7.85, -89))
	await _wait(0.6)
	bud.set_player_controlled(false)
	bud.puppet = true
	_check(one and bool(top_gate.get("_open")), "rigging: the top gate opens on Raff's slam and Bud's paw together")
	raff.place_at(Vector3(3, 3.45, -83))
	raff.set_facing(PI * 0.5)
	raff.puppet_move = Vector3(1, 0, 0)
	await _wait(1.4)
	raff.puppet_move = Vector3.ZERO
	_check(raff.global_position.x > 8.0, "rigging: Raff walks out through the gate onto the gangway (x %.1f)" % raff.global_position.x)
	level.queue_free()
	await get_tree().physics_frame
	return true


## The Big Top in the level itself: the ring gate on Raff's slam and Bud's
## bark at the bell, the folding boards crossed behind the drop, the glass
## screen and the eye from the balcony in the dark, the cart pulled over the
## gap, the throw up to the ledge, the lift on Bud's socket, and the flap at
## the back on Raff's slam.
func _test_bigtop_level() -> bool:
	var remove: Array[String] = ["Hazards"]
	var level := _level_copy("bigtop", remove)
	var raff := _puppet(RAFF_SCENE, level, Vector3(4, 0.05, -4), PI) as Raff
	var bud := _puppet(BUD_SCENE, level, Vector3(-4, 0.05, -3), PI) as Bud
	raff.partner = bud
	bud.partner = raff
	var raff_parts: Array[String] = ["slam", "clamp"]
	raff.apply_parts(raff_parts)
	var bud_parts: Array[String] = ["jets", "plug", "spring", "lamp", "speaker", "magnet"]
	bud.apply_parts(bud_parts)
	await _wait(0.6)
	# The ring gate.
	var ring_gate: Node = level.get_node("Pieces/RingGate")
	raff.puppet_jump()
	await _wait(0.3)
	raff.slam()
	await _wait(0.8)
	var half := not bool(ring_gate.get("_open"))
	bud.scan()
	await _wait(1.5)
	_check(half and bool(ring_gate.get("_open")), "bigtop: the ring gate opens on Raff's slam and Bud's bark at the bell")
	# The folding boards: start just after the second board comes back up, and
	# run straight over behind the drop.
	var fold_b: FoldPanel = level.get_node("Pieces/FoldB")
	var fold_a: FoldPanel = level.get_node("Pieces/FoldA")
	raff.place_at(Vector3(0, 0.05, -11.6))
	raff.set_facing(PI)
	var frames := 0
	var seen := false
	while frames < 900:
		if fold_b.current_angle() < -80.0:
			seen = true
		elif seen and fold_b.current_angle() > -1.0:
			break
		await get_tree().physics_frame
		frames += 1
	var cycled := seen and frames < 900
	await _wait(0.5)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(2.6)
	raff.puppet_move = Vector3.ZERO
	await _wait(0.3)
	_check(cycled and raff.global_position.z < -26.5 and raff.global_position.y > -0.5,
			"bigtop: Raff crosses the folding boards behind the drop (z %.1f, y %.2f)" % [raff.global_position.z, raff.global_position.y])
	frames = 0
	var dropped := false
	while frames < 600 and not dropped:
		dropped = fold_a.current_angle() < -80.0
		await get_tree().physics_frame
		frames += 1
	_check(dropped, "bigtop: the boards keep dropping on their timer")
	# The dark hall: the spring to the balcony, the bark at the glass, the beam.
	var glass: GlassPane = level.get_node("Pieces/Glass")
	var eye: LampSensor = level.get_node("Pieces/Eye")
	var hall_gate: Node = level.get_node("Pieces/HallGate")
	bud.place_at(Vector3(4.5, 0.05, -35.2))
	bud.set_facing(0.0)
	await _wait(0.5)
	bud.bounce(Bud.SPRING_MAX)
	bud.puppet_move = Vector3(0, 0, 1)
	await _wait(0.45)
	bud.puppet_move = Vector3.ZERO
	await _wait(1.0)
	_check(bud.is_on_floor() and bud.global_position.y > 3.3, "bigtop: Bud springs up onto the balcony (y %.2f)" % bud.global_position.y)
	bud.place_at(Vector3(4.2, 3.45, -34.0))
	bud.set_facing(PI)
	await _wait(0.8)
	var blocked := bud.lamp_is_on() and not eye.lit
	bud.scan()
	await _wait(1.5)
	_check(blocked and glass.broken and eye.lit and bool(hall_gate.get("_open")),
			"bigtop: from the balcony Bud barks the glass out and his lamp lights the eye (lamp on and eye dark first %s, glass broken %s, eye lit %s)" % [blocked, glass.broken, eye.lit])
	# The cart gap.
	var cart: MagnetCart = level.get_node("Pieces/Cart")
	bud.place_at(Vector3(0, 0.05, -55.6))
	bud.set_facing(PI)
	await _wait(0.5)
	bud.puppet_jump_held = true
	bud.puppet_move = Vector3(0, 0, -1)
	bud.spring_jump(1.0)
	await _wait(2.6)
	bud.puppet_move = Vector3.ZERO
	bud.puppet_jump_held = false
	await _wait(0.3)
	_check(bud.global_position.y > 2.5 and bud.global_position.z < -66.6,
			"bigtop: Bud springs and hovers over the gap (z %.1f, y %.2f)" % [bud.global_position.z, bud.global_position.y])
	raff.place_at(Vector3(0, 0.05, -57.6))
	raff.set_facing(PI)
	bud.place_at(Vector3(0, 2.65, -67.2))
	bud.set_facing(0.0)
	await _wait(0.6)
	bud.puppet = false
	bud.set_player_controlled(true)
	await _hold_ability(bud, 3.5)
	bud.set_player_controlled(false)
	bud.puppet = true
	_check(cart.along > 0.97 and raff.global_position.z < -63.0 and raff.global_position.y > -0.5,
			"bigtop: Bud pulls the cart over the gap with Raff on it (along %.2f)" % cart.along)
	bud.place_at(Vector3(3.5, 2.65, -70.0))
	raff.puppet_jump_held = true
	raff.puppet_move = Vector3(0, 0, -1)
	raff.puppet_jump()
	await _wait(0.35)
	raff.puppet_jump()
	await _wait(1.0)
	raff.puppet_move = Vector3.ZERO
	raff.puppet_jump_held = false
	await _wait(0.3)
	_check(raff.global_position.y > 2.5 and raff.global_position.z < -66.5,
			"bigtop: from the cart Raff jumps up onto the far side (z %.1f, y %.2f)" % [raff.global_position.z, raff.global_position.y])
	# The throw, the lift and the flap.
	raff.place_at(Vector3(0, 2.65, -73.4))
	raff.set_facing(PI)
	bud.place_at(Vector3(1.1, 2.65, -73.4))
	await _wait(0.5)
	raff.use_ability()
	await _wait(0.4)
	var lifted := raff.is_carrying()
	raff.set_facing(PI)
	await _wait(0.2)
	raff.use_ability()
	await _wait(2.0)
	_check(lifted and bud.is_on_floor() and bud.global_position.y > 6.9 and bud.global_position.z < -78.0,
			"bigtop: Raff throws Bud up onto the ledge (z %.1f, y %.2f)" % [bud.global_position.z, bud.global_position.y])
	var lift: Node3D = level.get_node("Pieces/Lift")
	var socket: PowerSocket = level.get_node("Pieces/LiftSocket")
	bud.place_at(socket.plug_point() + socket.outward() * 0.8 + Vector3(0, -socket.plug_point().y + 7.05, 0))
	await _wait(0.5)
	bud.use_ability()
	await _wait(0.4)
	_check(bud.is_plugged_in() and bool(lift.get("active")), "bigtop: Bud plugs in on the ledge and the lift runs")
	raff.place_at(Vector3(-4.0, 2.65, -76.4))
	frames = 0
	while frames < 600 and lift.global_position.y < 6.6:
		await get_tree().physics_frame
		frames += 1
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(0.6)
	raff.puppet_move = Vector3.ZERO
	await _wait(0.3)
	_check(raff.global_position.y > 6.9 and raff.global_position.z < -78.2,
			"bigtop: the lift brings Raff up to the ledge (z %.1f, y %.2f)" % [raff.global_position.z, raff.global_position.y])
	bud.unplug()
	var flap: Node = level.get_node("Pieces/FlapGate")
	var shut := not bool(flap.get("_open"))
	raff.place_at(Vector3(-2.5, 7.05, -82))
	await _wait(0.4)
	raff.puppet_jump()
	await _wait(0.3)
	raff.slam()
	await _wait(1.2)
	_check(shut and bool(flap.get("_open")), "bigtop: Raff's slam opens the flap at the back")
	raff.place_at(Vector3(0, 7.05, -84.0))
	raff.set_facing(PI)
	raff.puppet_move = Vector3(0, 0, -1)
	await _wait(0.8)
	raff.puppet_move = Vector3.ZERO
	_check(raff.global_position.z < -87.0 and raff.global_position.y > 6.5,
			"bigtop: Raff walks out through the flap (z %.1f)" % raff.global_position.z)
	level.queue_free()
	await get_tree().physics_frame
	return true


class _Target extends Node3D:
	var hits := 0
	var offs := 0

	func activate() -> void:
		hits += 1

	func deactivate() -> void:
		offs += 1
