extends Node3D
## Game scene: loads the current level, wires Raff, Bud, camera and HUD
## together, and handles swapping, gears, hits, checkpoints, Bud's parts and
## finishing the level.

const TITLE_SCENE := "res://scenes/title.tscn"
## The most gears one hit knocks loose.
const GEARS_PER_HIT := 3
## The cards after the last level: [title, story]. The Barker's offer and
## Raff's answer come before them, in The Big Top itself.
const ENDING: Array[Array] = [
	["Out", "They came out under the last of the canvas as the king pole went. Behind them the Stormfair folded itself flat, the way it does whenever it moves on, and the storm carried it off over the islands.\n\nThe Barker went with it. So did the reward."],
	["Lantern Rock", "Raff walked Bud back down to Lantern Rock. It took most of a week. Bud hovered over the worst of it and barked at everything else.\n\nRaff still works alone. Bud doesn't count."],
]

@onready var raff: PlayableCharacter = $Raff
@onready var bud: PlayableCharacter = $Bud
@onready var camera_rig: CameraRig = $CameraRig
@onready var hud: GameHUD = $HUD

var level: Node3D
var level_id := "sky"
var level_info: Dictionary
var active: PlayableCharacter
var gears := 0
var total_gears := 0
var level_complete := false
var _told_about_scan := false
## The parts this level gives back (see Parts).
var _level_parts: Array[String] = []
var _ability_shown := ""
## Gears picked up, most recent last. A hit knocks the last few loose.
var _taken: Array[Gear] = []
var _cheered_all := false
var _told_about_lanterns := false
var _told_about_throw := false


func _ready() -> void:
	_load_level()
	Music.play(String(level_info.get("music", "level")))

	_place(raff, "RaffSpawn")
	_place(bud, "BudSpawn")
	_apply_parts()

	hud.play_again_pressed.connect(get_tree().reload_current_scene)
	hud.title_pressed.connect(_open_title.bind(false))
	hud.levels_pressed.connect(_open_title.bind(true))
	hud.next_level_pressed.connect(_play_next)
	_level_parts = Parts.for_level(level_id)
	var missing := _missing_hint()
	for goal in get_tree().get_nodes_in_group("goal"):
		goal.connect("reached", _on_goal_reached)
		if not missing.is_empty():
			goal.set("locked_hint", missing)
	for node in get_tree().get_nodes_in_group("bud_parts"):
		var part := node as BudPart
		if PlayerProfile.has_part(part.part_id):
			part.stop_rides(true)
			part.remove_from_group("bud_parts")
			part.queue_free()
		else:
			part.collected.connect(_on_part_collected)
	hud.broadcast_started.connect((bud as Bud).show_broadcast)

	raff.partner = bud
	bud.partner = raff
	(raff as Raff).threw_partner.connect(_on_threw_partner)
	camera_rig.target = raff
	var facing := raff.get_facing_direction()
	camera_rig.yaw = atan2(-facing.x, -facing.z)
	camera_rig.snap_to_target()
	_set_active(raff, false)

	for gear in get_tree().get_nodes_in_group("gears"):
		total_gears += 1
		gear.connect("collected", _on_gear_collected.bind(gear))
	hud.set_gears(gears, total_gears)
	for c: PlayableCharacter in [raff, bud]:
		c.hit_taken.connect(_on_hit.bind(c))
	for cp in get_tree().get_nodes_in_group("checkpoints"):
		(cp as Checkpoint).lit.connect(_on_checkpoint_lit)
		(cp as Checkpoint).reached.connect(_on_checkpoint_reached)

	if not PlayerProfile.intro_seen_for(level_id):
		hud.show_card(String(level_info["name"]), String(level_info.get("story", "")),
				String(level_info.get("tip", "")), _on_intro_done)
	else:
		_show_controls_hint()


func _load_level() -> void:
	level_id = PlayerProfile.current_level
	var i := Levels.index_of(level_id)
	if not Levels.is_available(i):
		level_id = Levels.LIST[0]["id"]
	level_info = Levels.get_level(level_id)
	var packed: PackedScene = load(String(level_info["scene"]))
	level = packed.instantiate()
	add_child(level)
	move_child(level, 0)


func _apply_parts() -> void:
	var owned := PlayerProfile.owned_parts()
	raff.apply_parts(owned)
	bud.apply_parts(owned)


func _place(c: PlayableCharacter, marker_name: String) -> void:
	var marker := level.get_node_or_null(marker_name) as Node3D
	if marker:
		c.place_at(marker.global_position)
		c.set_facing(marker.global_rotation.y + PI)


func _on_intro_done() -> void:
	PlayerProfile.mark_intro_seen(level_id)
	_show_controls_hint()


func _show_controls_hint() -> void:
	if level_id != Levels.LIST[0]["id"]:
		return
	if DisplayServer.is_touchscreen_available():
		hud.show_hint("Left side: move   •   JUMP, twice for a double jump   •   PUNCH   •   SWAP to Bud", 6.0)
	else:
		hud.show_hint("Move: WASD / left stick   •   Jump: Space / A   •   Punch: X / Shift   •   Swap: Tab / Y", 6.0)


func _process(_delta: float) -> void:
	if level_complete:
		return
	if Input.is_action_just_pressed("switch_character"):
		_set_active(bud if active == raff else raff, true)
	_refresh_ability_label()


## The touch ability button follows what the ability does right now, such
## as PLUG beside a socket.
func _refresh_ability_label() -> void:
	var label := active.current_ability_label()
	if label == _ability_shown:
		return
	_ability_shown = label
	var touch := hud.get_node_or_null("TouchControls")
	if touch:
		touch.call("set_ability", label)


func _open_title(show_levels: bool) -> void:
	PlayerProfile.open_level_select = show_levels
	get_tree().change_scene_to_file(TITLE_SCENE)


func _play_next() -> void:
	var next := Levels.next_id(level_id)
	if next.is_empty():
		_open_title(true)
		return
	PlayerProfile.current_level = next
	PlayerProfile.save_profile()
	get_tree().reload_current_scene()


func _set_active(character: PlayableCharacter, announce: bool) -> void:
	# Swapping while Raff holds Bud up sets Bud down first.
	if character != active:
		(raff as Raff).drop_partner()
	active = character
	raff.set_player_controlled(character == raff)
	bud.set_player_controlled(character == bud)
	camera_rig.target = character
	hud.set_active_character(character.display_name, character.hud_color)
	_refresh_ability_label()
	if announce and character == bud and not _told_about_scan:
		_told_about_scan = true
		var key := GameInput.ability_key("SCAN")
		hud.show_hint("Playing as Bud. %s sweeps for hidden gears, and his paw works the paw plates." % key, 5.0)
	if announce:
		character.celebrate()
		Fx.sparkle(character, character.global_position + Vector3.UP * 0.6, character.hud_color, 16)
		Fx.ring_pop(character, character.global_position + Vector3.UP * 0.05, character.hud_color, 1.8)
		Sfx.play("swap")
		if character == bud:
			Sfx.play("bark", 1.0, 0.0, 0.08)


## A throw hands the controls to Bud for the flight.
func _on_threw_partner() -> void:
	_set_active(bud, false)
	if not _told_about_throw:
		_told_about_throw = true
		hud.show_hint("You're Bud until he lands. Hold %s to hover." % GameInput.jump_key(), 4.0)


func _on_gear_collected(_by: Node3D, gear: Gear) -> void:
	_taken.append(gear)
	gears += 1
	hud.set_gears(gears, total_gears)
	(bud as Bud).emote_happy(1.2)
	if gears == total_gears and not _cheered_all:
		_cheered_all = true
		hud.show_hint("That's every gear here.", 5.0)
		Sfx.play("cheer", 1.0, 0.0, 0.0)
		Sfx.play("bark", 1.0, 0.0, 0.08)
		for c: PlayableCharacter in [raff, bud]:
			c.celebrate()
			Fx.confetti(c, c.global_position + Vector3.UP, 50)


## A hit knocks the last few gears picked up loose around whoever took it.
func _on_hit(_from: Vector3, c: PlayableCharacter) -> void:
	if level_complete:
		return
	var count := mini(GEARS_PER_HIT, _taken.size())
	if count == 0:
		return
	# Spread evenly all round, so they don't all fly the way the hit throws
	# the character.
	var start := randf() * TAU
	for i in count:
		var source: Gear = _taken.pop_back()
		gears -= 1
		var loose := LooseGear.new()
		loose.source = source
		var a := start + TAU * i / count
		var dir := Vector3(cos(a), 0.0, sin(a))
		loose.velocity = dir * randf_range(2.5, 3.5) + Vector3.UP * randf_range(6.0, 7.5)
		level.add_child(loose)
		loose.global_position = c.global_position + Vector3.UP * 1.0
		loose.regained.connect(_on_gear_regained)
		loose.lost.connect(_on_gear_lost)
	hud.set_gears(gears, total_gears)
	Sfx.play("drop", 1.0, 0.0, 0.03)


func _on_gear_regained(source: Gear) -> void:
	_taken.append(source)
	gears += 1
	hud.set_gears(gears, total_gears)


func _on_gear_lost(source: Gear) -> void:
	source.restore()


## The last lantern a character reached is where a fall puts them back.
func _on_checkpoint_reached(cp: Checkpoint, by: PlayableCharacter) -> void:
	by.checkpoint = cp.spot(0 if by == raff else 1)


func _on_checkpoint_lit(_cp: Checkpoint) -> void:
	if not _told_about_lanterns:
		_told_about_lanterns = true
		hud.show_hint("Lantern lit. Fall after this and you come back here.", 3.5)


## What the goal says while one of this level's parts is still missing, or "".
func _missing_hint() -> String:
	for id in _level_parts:
		if not PlayerProfile.has_part(id):
			return String(Parts.get_part(id)["missing"])
	return ""


func _on_part_collected(part_id: String, _by: PlayableCharacter) -> void:
	PlayerProfile.add_part(part_id)
	_apply_parts()
	var missing := _missing_hint()
	for goal in get_tree().get_nodes_in_group("goal"):
		if missing.is_empty():
			goal.call("unlock")
		else:
			goal.set("locked_hint", missing)
	var part := Parts.get_part(part_id)
	(bud as Bud).emote_happy(3.0)
	if part.get("who", "bud") == "raff":
		raff.celebrate()
		Sfx.play("cheer", 1.0, -4.0, 0.0)
	else:
		bud.celebrate()
		Sfx.play("bark", 1.0, 0.0, 0.08)
	# Let the pickup finish its flourish before the card pauses the game. The
	# timer stops while paused, so the card can't open over the pause menu.
	await get_tree().create_timer(0.7, false).timeout
	if level_complete:
		return
	hud.show_card(String(part["name"]), String(part["found"]), String(part["use"]),
			hud.show_broadcast.bind(String(part["barker"]), 5.5))


func _on_goal_reached(by: PlayableCharacter) -> void:
	if level_complete:
		return
	level_complete = true
	var other := bud if by == raff else raff
	other._teleport_to_partner()
	raff.frozen = true
	bud.frozen = true
	Music.duck(3.0)
	Sfx.play("fanfare", 1.0, 0.0, 0.0)
	(bud as Bud).emote_happy(6.0)

	var ratio := float(gears) / maxf(total_gears, 1)
	var stars := 3 if ratio >= 1.0 else (2 if ratio >= 0.6 else 1)
	PlayerProfile.record_result(level_id, gears, total_gears, stars)

	# A few rounds of happy jumps and confetti.
	for i in 3:
		for c: PlayableCharacter in [raff, bud]:
			c.celebrate()
			Fx.confetti(c, c.global_position + Vector3.UP * 0.8, 35)
		if i == 0:
			Sfx.play("bark", 1.0, 0.0, 0.08)
		await get_tree().create_timer(0.7).timeout

	if Levels.index_of(level_id) == Levels.LIST.size() - 1:
		await _play_ending()

	var next := Levels.next_id(level_id)
	var next_name := String(Levels.get_level(next)["name"]) if not next.is_empty() else ""
	hud.show_level_complete(gears, total_gears, stars, next_name)


## The story's last cards, one after another.
func _play_ending() -> void:
	for i in ENDING.size():
		var card: Array = ENDING[i]
		var last := i == ENDING.size() - 1
		hud.show_card(String(card[0]), String(card[1]), "", func() -> void: pass, "The end" if last else "Go on")
		await hud.card_closed
