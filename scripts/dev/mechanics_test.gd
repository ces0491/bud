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
	# Switches and sockets name their targets by path, which a moved node breaks.
	var dangling := 0
	for piece in level.find_children("*", "", true, false):
		if not "targets" in piece:
			continue
		for path: NodePath in piece.get("targets"):
			var target := piece.get_node_or_null(path)
			if target == null or not target.has_method("activate"):
				dangling += 1
	_check(dangling == 0, "every switch and socket in '%s' reaches its targets" % id)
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
