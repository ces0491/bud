extends Node3D
## Game scene: loads the current level, wires the boy, Bud, camera and HUD
## together, and handles swapping, gears and finishing the level.

const CREATOR_SCENE := "res://scenes/character_creator.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"

@onready var boy: PlayableCharacter = $Boy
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
var _told_about_sniff := false


func _ready() -> void:
	_load_level()
	Music.play(String(level_info.get("music", "level")))

	# Dress the hero the way the player designed him.
	(boy as Boy).apply_appearance(PlayerProfile.appearance)
	boy.display_name = PlayerProfile.display_name()
	(bud as Bud).accent_color = PlayerProfile.bud_color
	bud.rebuild_visual()
	_place(boy, "BoySpawn")
	_place(bud, "BudSpawn")

	hud.change_look_pressed.connect(_open_creator)
	hud.play_again_pressed.connect(get_tree().reload_current_scene)
	hud.title_pressed.connect(_open_title.bind(false))
	hud.levels_pressed.connect(_open_title.bind(true))
	hud.next_level_pressed.connect(_play_next)
	for goal in get_tree().get_nodes_in_group("goal"):
		goal.connect("reached", _on_goal_reached)

	boy.partner = bud
	bud.partner = boy
	camera_rig.target = boy
	var facing := boy.get_facing_direction()
	camera_rig.yaw = atan2(-facing.x, -facing.z)
	camera_rig.snap_to_target()
	_set_active(boy, false)

	for gear in get_tree().get_nodes_in_group("gears"):
		total_gears += 1
		gear.connect("collected", _on_gear_collected)
	hud.set_gears(gears, total_gears)

	if not PlayerProfile.intro_seen_for(level_id):
		hud.show_intro(String(level_info["name"]), String(level_info.get("story", "")),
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
		hud.show_hint("Left side: move   •   JUMP: jump (twice to double-jump)   •   SWAP: play as Bud", 6.0)
	else:
		hud.show_hint("Move: WASD / Left stick   •   Jump: Space / A   •   Swap to Bud: Tab / Y", 6.0)


func _process(_delta: float) -> void:
	if level_complete:
		return
	if Input.is_action_just_pressed("switch_character"):
		_set_active(bud if active == boy else boy, true)


func _open_creator() -> void:
	get_tree().change_scene_to_file(CREATOR_SCENE)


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
	active = character
	boy.set_player_controlled(character == boy)
	bud.set_player_controlled(character == bud)
	camera_rig.target = character
	hud.set_active_character(character.display_name, character.hud_color)
	var touch := hud.get_node_or_null("TouchControls")
	if touch:
		touch.call("set_ability", "SNIFF" if character == bud else "")
	if announce and character == bud and not _told_about_sniff:
		_told_about_sniff = true
		var key := "SNIFF" if DisplayServer.is_touchscreen_available() else "X / Shift / gamepad X"
		hud.show_hint("You're Bud! Press %s to sniff out hidden gears. Bud's paw also works special switches." % key, 5.0)
	if announce:
		character.celebrate()
		Fx.sparkle(character, character.global_position + Vector3.UP * 0.6, character.hud_color, 16)
		Fx.ring_pop(character, character.global_position + Vector3.UP * 0.05, character.hud_color, 1.8)
		Sfx.play("swap")
		if character == bud:
			Sfx.play("bark", 1.0, 0.0, 0.08)


func _on_gear_collected(_by: Node3D) -> void:
	gears += 1
	hud.set_gears(gears, total_gears)
	(bud as Bud).emote_happy(1.2)
	if gears == total_gears:
		hud.show_hint("You found every gear! Bud is SO proud of you!", 5.0)
		Sfx.play("cheer", 1.0, 0.0, 0.0)
		Sfx.play("bark", 1.0, 0.0, 0.08)
		for c: PlayableCharacter in [boy, bud]:
			c.celebrate()
			Fx.confetti(c, c.global_position + Vector3.UP, 50)


func _on_goal_reached(by: PlayableCharacter) -> void:
	if level_complete:
		return
	level_complete = true
	var other := bud if by == boy else boy
	other._teleport_to_partner()
	boy.frozen = true
	bud.frozen = true
	Music.duck(3.0)
	Sfx.play("fanfare", 1.0, 0.0, 0.0)
	(bud as Bud).emote_happy(6.0)

	var ratio := float(gears) / maxf(total_gears, 1)
	var stars := 3 if ratio >= 1.0 else (2 if ratio >= 0.6 else 1)
	PlayerProfile.record_result(level_id, gears, total_gears, stars)

	# A few rounds of happy jumps and confetti.
	for i in 3:
		for c: PlayableCharacter in [boy, bud]:
			c.celebrate()
			Fx.confetti(c, c.global_position + Vector3.UP * 0.8, 35)
		if i == 0:
			Sfx.play("bark", 1.0, 0.0, 0.08)
		await get_tree().create_timer(0.7).timeout

	var next := Levels.next_id(level_id)
	var next_name := String(Levels.get_level(next)["name"]) if not next.is_empty() else ""
	hud.show_level_complete(gears, total_gears, stars, next_name)
