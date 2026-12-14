class_name GameHUD
extends CanvasLayer
## In-game UI: who you're playing as, gear count, hints, pause menu,
## story intro card and the Level Complete card.

signal change_look_pressed
signal play_again_pressed
signal title_pressed
signal levels_pressed
signal next_level_pressed

var _who: Label
var _gears: Label
var _hint: Label
var _hint_tween: Tween
var _pause_button: Button
var _pause_layer: Control
var _intro_layer: Control
var _intro_done: Callable
var _complete := false
var _waiting_cooldown := 0.0


func _process(delta: float) -> void:
	_waiting_cooldown = maxf(_waiting_cooldown - delta, 0.0)


## Called (via the "hud" group) when the partner can't follow.
func show_waiting(character_name: String) -> void:
	if _waiting_cooldown > 0.0 or _complete:
		return
	_waiting_cooldown = 25.0
	var key := "SWAP" if DisplayServer.is_touchscreen_available() else "Tab / Y"
	show_hint("%s can't follow you here, so they'll wait. Press %s to go and fetch them!" % [character_name, key], 4.5)


func _enter_tree() -> void:
	add_to_group("hud")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var touch := get_node_or_null("TouchControls")
	if touch:
		touch.process_mode = Node.PROCESS_MODE_PAUSABLE

	_who = _make_label(34)
	_who.position = Vector2(28, 20)

	_pause_button = UiStyle.button("II", UiStyle.PURPLE, Color.WHITE, toggle_pause, Vector2(76, 64), 26)
	_pause_button.position = Vector2(28, 76)
	add_child(_pause_button)

	_gears = _make_label(34)
	_gears.anchor_left = 1.0
	_gears.anchor_right = 1.0
	_gears.offset_left = -360
	_gears.offset_right = -28
	_gears.offset_top = 20
	_gears.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_hint = _make_label(28)
	_hint.anchor_left = 0.1
	_hint.anchor_right = 0.9
	_hint.offset_top = 130
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.modulate.a = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _intro_layer and (event.is_action_pressed("jump") or event.is_action_pressed("ui_accept")):
		_close_intro()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu") and not _complete and _intro_layer == null:
		toggle_pause()
		get_viewport().set_input_as_handled()


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	var settings := LabelSettings.new()
	settings.font = UiStyle.font()
	settings.font_size = font_size
	settings.font_color = Color.WHITE
	settings.outline_size = 12
	settings.outline_color = Color(0.3, 0.2, 0.5)
	label.label_settings = settings
	add_child(label)
	return label


func set_active_character(character_name: String, color: Color) -> void:
	_who.text = "Playing as %s" % character_name
	_who.label_settings.font_color = color


func set_gears(count: int, total: int) -> void:
	_gears.text = "Gears %d / %d" % [count, total]
	if count > 0:
		_gears.pivot_offset = Vector2(_gears.size.x, _gears.size.y * 0.5)
		_gears.scale = Vector2(1.35, 1.35)
		_gears.modulate = Color(1.0, 0.9, 0.4)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_gears, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_gears, "modulate", Color.WHITE, 0.4)


func show_hint(text: String, duration: float = 4.0) -> void:
	_hint.text = text
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.25)
	_hint_tween.tween_interval(duration)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.5)


func _release_inputs() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back", "jump", "ability", "switch_character"]:
		Input.action_release(action)


func _set_touch_visible(on: bool) -> void:
	var touch := get_node_or_null("TouchControls")
	if touch:
		touch.visible = on and DisplayServer.is_touchscreen_available()


# --- Pause ---------------------------------------------------------------------

func toggle_pause() -> void:
	if _pause_layer:
		_close_pause()
	else:
		_open_pause()


func _open_pause() -> void:
	if _complete:
		return
	get_tree().paused = true
	_release_inputs()
	_set_touch_visible(false)
	_pause_button.visible = false
	var parts := UiStyle.overlay(self)
	_pause_layer = parts[0]
	var card: PanelContainer = parts[1]
	var col: VBoxContainer = parts[2]

	col.add_child(UiStyle.label("Paused", 52, UiStyle.PURPLE))
	col.add_child(_volume_row("Music", Settings.music_volume, Settings.set_music_volume, UiStyle.PURPLE))
	col.add_child(_volume_row("Sounds", Settings.sfx_volume, _on_sfx_volume, UiStyle.MINT))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	col.add_child(grid)
	grid.add_child(UiStyle.button("Resume", UiStyle.SUNNY, UiStyle.INK, _close_pause))
	grid.add_child(UiStyle.button("Restart", UiStyle.MINT, UiStyle.INK, func() -> void:
		get_tree().paused = false
		play_again_pressed.emit()
	))
	grid.add_child(UiStyle.button("Change look", UiStyle.PURPLE, Color.WHITE, func() -> void:
		get_tree().paused = false
		change_look_pressed.emit()
	))
	grid.add_child(UiStyle.button("Title screen", Color(1.0, 0.6, 0.72), Color.WHITE, func() -> void:
		get_tree().paused = false
		title_pressed.emit()
	))
	UiStyle.pop_in(card, _pause_layer)


func _on_sfx_volume(v: float) -> void:
	Settings.set_sfx_volume(v)
	Sfx.play("click", 1.0, 0.0, 0.0)


func _volume_row(text: String, value: float, on_change: Callable, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var l := UiStyle.label(text, 26)
	l.custom_minimum_size.x = 120
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(l)
	var s := UiStyle.slider(value, on_change, color)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	return row


func _close_pause() -> void:
	if _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
	_pause_button.visible = true
	_set_touch_visible(true)
	get_tree().paused = false


# --- Story intro -------------------------------------------------------------------

func show_intro(title: String, story_text: String, tip_text: String, on_done: Callable) -> void:
	_intro_done = on_done
	get_tree().paused = true
	_set_touch_visible(false)
	_pause_button.visible = false
	var parts := UiStyle.overlay(self)
	_intro_layer = parts[0]
	var card: PanelContainer = parts[1]
	var col: VBoxContainer = parts[2]
	card.custom_minimum_size.x = 640
	col.add_child(UiStyle.label(title, 50, UiStyle.PURPLE))
	var story := UiStyle.label(story_text, 26)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size.x = 560
	col.add_child(story)
	if not tip_text.is_empty():
		var tip := UiStyle.label(tip_text, 22, Color(0.5, 0.42, 0.7))
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size.x = 560
		col.add_child(tip)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	row.add_child(UiStyle.button("Let's go!", UiStyle.SUNNY, UiStyle.INK, _close_intro, Vector2(260, 76), 32))
	UiStyle.pop_in(card, _intro_layer)


func _close_intro() -> void:
	if _intro_layer == null:
		return
	_intro_layer.queue_free()
	_intro_layer = null
	_pause_button.visible = true
	_set_touch_visible(true)
	get_tree().paused = false
	if _intro_done.is_valid():
		_intro_done.call()


# --- Level complete ---------------------------------------------------------------

func show_level_complete(gear_count: int, total: int, stars: int, next_level_name: String = "") -> void:
	_complete = true
	_set_touch_visible(false)
	_pause_button.visible = false
	_release_inputs()

	var parts := UiStyle.overlay(self)
	var shade: ColorRect = parts[0]
	var card: PanelContainer = parts[1]
	var col: VBoxContainer = parts[2]

	col.add_child(UiStyle.label("Level Complete!", 52, UiStyle.PURPLE))
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 12)
	col.add_child(star_row)
	var star_labels: Array[Label] = []
	for i in 3:
		var s := UiStyle.label("\u2605", 72, Color(1.0, 0.8, 0.25) if i < stars else Color(0.85, 0.83, 0.92))
		s.scale = Vector2.ZERO
		star_row.add_child(s)
		star_labels.append(s)
	col.add_child(UiStyle.label("Gears found: %d / %d" % [gear_count, total], 30))
	var cheer := "Bud thinks you're AMAZING!" if stars == 3 else "Bud wants to find the rest with you!"
	col.add_child(UiStyle.label(cheer, 24))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	if not next_level_name.is_empty():
		row.add_child(UiStyle.button("Next level", UiStyle.SUNNY, UiStyle.INK, next_level_pressed.emit))
		row.add_child(UiStyle.button("Play again", UiStyle.MINT, UiStyle.INK, play_again_pressed.emit, Vector2(200, 72)))
	else:
		row.add_child(UiStyle.button("Play again", UiStyle.SUNNY, UiStyle.INK, play_again_pressed.emit))
	row.add_child(UiStyle.button("Levels", UiStyle.PURPLE, Color.WHITE, levels_pressed.emit, Vector2(180, 72)))
	if not next_level_name.is_empty():
		var unlocked := UiStyle.label("Up next: %s!" % next_level_name, 22, Color(0.5, 0.42, 0.7))
		col.add_child(unlocked)

	var tw := UiStyle.pop_in(card, shade)
	for i in star_labels.size():
		var s := star_labels[i]
		tw.tween_callback(func() -> void:
			s.pivot_offset = s.size * 0.5
			if i < stars:
				Sfx.play("click", 1.0 + i * 0.25, 0.0, 0.0)
		).set_delay(0.45 + i * 0.25)
		tw.tween_property(s, "scale", Vector2.ONE, 0.4).set_delay(0.45 + i * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
