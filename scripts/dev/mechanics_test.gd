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

var _failures := 0


func _ready() -> void:
	await _run()
	print("mechanics_test: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	await _test_crate()
	await _test_striker()
	await _test_paw_plate()
	await _test_scan()
	for id: String in ["sky", "workshop"]:
		await _test_level_loads(id)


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


func _test_crate() -> void:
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


func _test_striker() -> void:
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


func _test_paw_plate() -> void:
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


func _test_scan() -> void:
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


func _test_level_loads(id: String) -> void:
	var saved := PlayerProfile.current_level
	PlayerProfile.current_level = id
	var main: Node3D = load(MAIN_SCENE).instantiate()
	add_child(main)
	await _wait(0.3)
	var level: Node3D = main.get("level")
	var ok := level != null and level.get_node_or_null("RaffSpawn") != null and level.get_node_or_null("BudSpawn") != null
	var gears := get_tree().get_nodes_in_group("gears").size()
	_check(ok and gears > 0, "level '%s' loads with spawns and %d gears" % [id, gears])
	main.queue_free()
	get_tree().paused = false
	PlayerProfile.current_level = saved
	await get_tree().physics_frame


## Counts activate() calls.
class _Target extends Node3D:
	var hits := 0

	func activate() -> void:
		hits += 1
