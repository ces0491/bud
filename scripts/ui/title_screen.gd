extends Node3D
## Title screen: the hero and Bud on a little stage under a floating
## B-U-D toy-block logo. New players go to the character creator first.

const GAME_SCENE := "res://scenes/main.tscn"
const CREATOR_SCENE := "res://scenes/character_creator.tscn"

@onready var boy: Boy = $Boy
@onready var bud: Bud = $Bud

var _leaving := false
var _cheer_timer := 1.5
var _ui_root: Control
var _select_layer: Control


func _ready() -> void:
	Music.play("menu")
	boy.apply_appearance(PlayerProfile.appearance)
	bud.accent_color = PlayerProfile.bud_color
	bud.rebuild_visual()
	boy.set_facing(0.25)
	bud.set_facing(-0.35)
	_build_ui()
	if PlayerProfile.open_level_select:
		PlayerProfile.open_level_select = false
		_show_level_select()


func _physics_process(delta: float) -> void:
	_cheer_timer -= delta
	if _cheer_timer <= 0.0 and not _leaving:
		_cheer_timer = randf_range(2.5, 4.0)
		var c: PlayableCharacter = [boy, bud].pick_random()
		c.celebrate()
		if c == bud:
			Sfx.play("bark", 1.0, -8.0, 0.1)


func _unhandled_input(event: InputEvent) -> void:
	if _select_layer != null:
		if event.is_action_pressed("menu"):
			_close_level_select()
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		_play()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_ui_root = root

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
	if not PlayerProfile.has_saved_profile():
		_leaving = true
		Sfx.play("cheer", 1.0, 0.0, 0.0)
		boy.celebrate()
		bud.celebrate()
		await get_tree().create_timer(0.5).timeout
		get_tree().change_scene_to_file(CREATOR_SCENE)
		return
	_show_level_select()


func _start_level(id: String) -> void:
	if _leaving:
		return
	_leaving = true
	PlayerProfile.current_level = id
	PlayerProfile.save_profile()
	_close_level_select()
	Sfx.play("cheer", 1.0, 0.0, 0.0)
	boy.celebrate()
	bud.celebrate()
	bud.emote_happy(2.0)
	Fx.confetti(boy, Vector3(0, 0.8, 0.3), 50)
	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file(GAME_SCENE)


func _show_level_select() -> void:
	if _select_layer != null:
		return
	var parts := UiStyle.overlay(_ui_root)
	_select_layer = parts[0]
	var card: PanelContainer = parts[1]
	var col: VBoxContainer = parts[2]
	col.add_child(UiStyle.label("Choose a level", 46, UiStyle.PURPLE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for i in Levels.LIST.size():
		row.add_child(_level_card(i))
	var back_row := HBoxContainer.new()
	back_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(back_row)
	back_row.add_child(UiStyle.button("Back", Color(0.85, 0.83, 0.95), UiStyle.INK, _close_level_select, Vector2(180, 64), 26))
	UiStyle.pop_in(card, _select_layer)


func _level_card(i: int) -> Control:
	var info: Dictionary = Levels.LIST[i]
	var id := String(info["id"])
	var color: Color = info["color"]
	var available := Levels.is_available(i)
	var unlocked := Levels.is_unlocked(i)
	var playable := available and unlocked

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color if playable else Color(0.88, 0.86, 0.94)
	sb.set_corner_radius_all(26)
	sb.set_content_margin_all(16)
	sb.border_width_bottom = 6
	sb.border_color = (color if playable else Color(0.88, 0.86, 0.94)).darkened(0.25)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(220, 250)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	var number := UiStyle.label(str(i + 1), 54, Color.WHITE, true)
	box.add_child(number)
	var title := UiStyle.label(String(info["name"]), 24, Color.WHITE if playable else Color(0.55, 0.5, 0.7), playable)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 188
	box.add_child(title)

	if playable:
		var stars := PlayerProfile.stars_for(id)
		var star_text := ""
		for s in 3:
			star_text += "\u2605" if s < stars else "\u2606"
		box.add_child(UiStyle.label(star_text, 32, Color(1.0, 0.95, 0.6), true))
		box.add_child(UiStyle.button("Play", UiStyle.SUNNY, UiStyle.INK, _start_level.bind(id), Vector2(150, 60), 26))
	elif available:
		box.add_child(UiStyle.label("Finish level %d\nto unlock" % i, 20, Color(0.55, 0.5, 0.7)))
	else:
		box.add_child(UiStyle.label("Coming soon!", 22, Color(0.55, 0.5, 0.7)))
	return panel


func _close_level_select() -> void:
	if _select_layer:
		_select_layer.queue_free()
		_select_layer = null


func _change_look() -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file(CREATOR_SCENE)
