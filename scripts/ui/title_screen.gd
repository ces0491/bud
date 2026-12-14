extends Node3D
## Title screen: the hero and Bud on a little stage under a floating
## B-U-D toy-block logo. New players go to the character creator first.

const GAME_SCENE := "res://scenes/main.tscn"
const CREATOR_SCENE := "res://scenes/character_creator.tscn"

@onready var boy: Boy = $Boy
@onready var bud: Bud = $Bud

var _leaving := false
var _cheer_timer := 1.5


func _ready() -> void:
	Music.play("menu")
	boy.apply_appearance(PlayerProfile.appearance)
	bud.accent_color = PlayerProfile.bud_color
	bud.rebuild_visual()
	boy.set_facing(0.25)
	bud.set_facing(-0.35)
	_build_ui()


func _physics_process(delta: float) -> void:
	_cheer_timer -= delta
	if _cheer_timer <= 0.0 and not _leaving:
		_cheer_timer = randf_range(2.5, 4.0)
		var c: PlayableCharacter = [boy, bud].pick_random()
		c.celebrate()
		if c == bud:
			Sfx.play("bark", 1.0, -8.0, 0.1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		_play()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var bottom := VBoxContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_top = -210
	bottom.offset_bottom = -26
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 14)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)

	var tagline := "A Toy Sky Adventure"
	if not PlayerProfile.player_name.strip_edges().is_empty():
		tagline = "Welcome back, %s!" % PlayerProfile.display_name()
	bottom.add_child(UiStyle.label(tagline, 34, Color.WHITE, true))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	bottom.add_child(row)
	row.add_child(UiStyle.button("Play!", UiStyle.SUNNY, UiStyle.INK, _play, Vector2(280, 84), 36))
	row.add_child(UiStyle.button("Change look", UiStyle.PURPLE, Color.WHITE, _change_look, Vector2(240, 84), 28))


func _play() -> void:
	if _leaving:
		return
	_leaving = true
	Sfx.play("cheer", 1.0, 0.0, 0.0)
	boy.celebrate()
	bud.celebrate()
	bud.emote_happy(2.0)
	Fx.confetti(boy, Vector3(0, 0.8, 0.3), 50)
	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file(GAME_SCENE if PlayerProfile.has_saved_profile() else CREATOR_SCENE)


func _change_look() -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file(CREATOR_SCENE)
