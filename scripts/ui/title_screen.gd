extends Node3D
## Title screen: Raff and Bud on a carnival stage under a lit BUD sign,
## with the Stormfair on the horizon. New players go straight into the first
## level.

const GAME_SCENE := "res://scenes/main.tscn"

@onready var raff: Raff = $Raff
@onready var bud: Bud = $Bud

var _leaving := false
var _cheer_timer := 1.5
var _ui_root: Control
var _select_layer: Control


func _ready() -> void:
	Music.play("menu")
	raff.set_facing(0.25)
	bud.set_facing(-0.35)
	_build_ui()
	if PlayerProfile.open_level_select:
		PlayerProfile.open_level_select = false
		_show_level_select()


func _physics_process(delta: float) -> void:
	_cheer_timer -= delta
	if _cheer_timer <= 0.0 and not _leaving:
		_cheer_timer = randf_range(2.5, 4.0)
		var c: PlayableCharacter = [raff, bud].pick_random()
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

	bottom.add_child(UiStyle.label("Raff and Bud against the Stormfair", 34, UiStyle.TEXT, true))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	bottom.add_child(row)
	row.add_child(UiStyle.button("Play", UiStyle.PRIMARY, UiStyle.INK, _play, Vector2(280, 84), 36))


func _play() -> void:
	if _leaving:
		return
	if not PlayerProfile.has_saved_profile():
		_start_level(String(Levels.LIST[0]["id"]))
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
	raff.celebrate()
	bud.celebrate()
	bud.emote_happy(2.0)
	Fx.confetti(raff, Vector3(0, 0.8, 0.3), 50)
	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file(GAME_SCENE)


func _show_level_select() -> void:
	if _select_layer != null:
		return
	var parts := UiStyle.overlay(_ui_root)
	_select_layer = parts[0]
	var card: PanelContainer = parts[1]
	var col: VBoxContainer = parts[2]
	col.add_child(UiStyle.label("CHOOSE A LEVEL", 42, UiStyle.TRIM))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	col.add_child(grid)
	for i in Levels.LIST.size():
		grid.add_child(_level_card(i))
	var back_row := HBoxContainer.new()
	back_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(back_row)
	back_row.add_child(UiStyle.button("Back", UiStyle.MUTED, UiStyle.TEXT, _close_level_select, Vector2(180, 64), 26))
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
	sb.bg_color = color if playable else UiStyle.MUTED
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 5
	sb.border_color = UiStyle.TRIM if playable else UiStyle.MUTED.darkened(0.3)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(206, 212)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	var number := UiStyle.label(str(i + 1), 36, UiStyle.TEXT, true)
	box.add_child(number)
	var title := UiStyle.label(String(info["name"]), 22, UiStyle.TEXT if playable else UiStyle.DIM, playable)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(180, 56)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(title)

	if playable:
		var stars := PlayerProfile.stars_for(id)
		var star_row := HBoxContainer.new()
		star_row.alignment = BoxContainer.ALIGNMENT_CENTER
		star_row.add_theme_constant_override("separation", 3)
		for s in 3:
			star_row.add_child(StarIcon.new(28.0, Palette.BRASS.lightened(0.2), s < stars))
		box.add_child(star_row)
		box.add_child(UiStyle.button("Play", UiStyle.PRIMARY, UiStyle.INK, _start_level.bind(id), Vector2(140, 50), 24))
	elif available:
		box.add_child(UiStyle.label("Finish level %d\nto unlock" % i, 18, UiStyle.DIM))
	else:
		box.add_child(UiStyle.label("Coming soon", 20, UiStyle.DIM))
	return panel


func _close_level_select() -> void:
	if _select_layer:
		_select_layer.queue_free()
		_select_layer = null
