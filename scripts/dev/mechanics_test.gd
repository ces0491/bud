extends Node3D
## Automated checks for the level mechanics: builds each piece on a test
## floor, drives Raff and Bud as puppets and checks the outcome. Prints one
## line per check and quits with exit code 1 if any fail. Run it headless:
##   godot --headless --path . res://scenes/dev/mechanics_test.tscn

const RAFF_SCENE := preload("res://scenes/characters/raff.tscn")
const BUD_SCENE := preload("res://scenes/characters/bud.tscn")
const MAIN_SCENE := "res://scenes/main.tscn"
const GATE_SCRIPT := preload("res://scripts/level/gate.gd")
const PAW_SCRIPT := preload("res://scripts/level/paw_switch.gd")
const GEAR_SCRIPT := preload("res://scripts/level/gear.gd")
const GOAL_SCRIPT := preload("res://scripts/level/goal_flag.gd")
const MOVING_SCRIPT := preload("res://scripts/level/moving_platform.gd")

var _failures := 0


func _ready() -> void:
	await _run()
	print("mechanics_test: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	_ran(await _test_crate(), "crate")
	_ran(await _test_striker(), "striker")
	_ran(await _test_paw_plate(), "paw plate")
	_ran(await _test_scan(), "scan")
	_ran(await _test_jets(), "jets")
	_ran(await _test_part_pickup(), "part pickup")
	_ran(await _test_socket(), "socket")
	_ran(await _test_platform_resumes(), "platform resumes")
	_ran(await _test_goal_lock(), "goal lock")
	_ran(await _test_slam(), "slam")
	_ran(await _test_spring(), "spring")
	_ran(await _test_carousel(), "carousel")
	_ran(await _test_hidden_part(), "hidden part")
	_ran(await _test_jump_takeoff(), "jump takeoff")
	_ran(await _test_follow(), "follow")
	_ran(await _test_follow_ferry(), "follow ferry")
	_ran(await _test_hits(), "hits")
	_ran(await _test_loose_gears(), "loose gears")
	_ran(await _test_checkpoint(), "checkpoint")
	_ran(await _test_steam_vent(), "steam vent")
	_ran(await _test_spark_coil(), "spark coil")
	_ran(await _test_gust(), "storm gust")
	_ran(await _test_windup(), "wind-up")
	_ran(await _test_hit_in_game(), "hit in game")
	for i in Levels.LIST.size():
		if Levels.is_available(i):
			var id := String(Levels.LIST[i]["id"])
			_ran(await _test_level_loads(id), "level '%s'" % id)
	_ran(_test_parts_have_levels(), "parts in levels")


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


## Counts activate() and deactivate() calls.
class _Target extends Node3D:
	var hits := 0
	var offs := 0

	func activate() -> void:
		hits += 1

	func deactivate() -> void:
		offs += 1
