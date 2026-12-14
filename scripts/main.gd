extends Node3D
## Wires the boy, Bud, camera and HUD together and handles character swapping.

@onready var boy: PlayableCharacter = $Boy
@onready var bud: PlayableCharacter = $Bud
@onready var camera_rig: CameraRig = $CameraRig
@onready var hud: GameHUD = $HUD

var active: PlayableCharacter
var gears := 0
var total_gears := 0


const CREATOR_SCENE := "res://scenes/character_creator.tscn"


func _ready() -> void:
	Music.play("level")
	# Dress the hero the way the player designed him.
	(boy as Boy).apply_appearance(PlayerProfile.appearance)
	boy.display_name = PlayerProfile.display_name()
	(bud as Bud).accent_color = PlayerProfile.bud_color
	bud.rebuild_visual()
	hud.change_look_pressed.connect(_open_creator)

	boy.partner = bud
	bud.partner = boy
	camera_rig.target = boy
	camera_rig.snap_to_target()
	_set_active(boy, false)

	for gear in get_tree().get_nodes_in_group("gears"):
		total_gears += 1
		gear.connect("collected", _on_gear_collected)
	hud.set_gears(gears, total_gears)

	if DisplayServer.is_touchscreen_available():
		hud.show_hint("Left side: move   •   JUMP: jump (twice to double-jump)   •   SWAP: play as Bud", 6.0)
	else:
		hud.show_hint("Move: WASD / Left stick   •   Jump: Space / A   •   Swap to Bud: Tab / Y", 6.0)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("switch_character"):
		_set_active(bud if active == boy else boy, true)
	if Input.is_action_just_pressed("menu"):
		_open_creator()


func _open_creator() -> void:
	get_tree().change_scene_to_file(CREATOR_SCENE)


func _set_active(character: PlayableCharacter, announce: bool) -> void:
	active = character
	boy.set_player_controlled(character == boy)
	bud.set_player_controlled(character == bud)
	camera_rig.target = character
	hud.set_active_character(character.display_name, character.hud_color)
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
