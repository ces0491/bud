class_name GameHUD
extends CanvasLayer
## In-game UI: who you're playing as, gear count, hints, the Barker's
## broadcasts, pause menu, story cards (level intros and parts found) and the
## Level Complete card.

signal play_again_pressed
signal title_pressed
signal levels_pressed
signal next_level_pressed
## A broadcast went up for this long; Bud's screen shows the Barker meanwhile.
signal broadcast_started(seconds: float)
signal card_closed

var _who: Label
var _gears: Label
var _hint: Label
var _hint_tween: Tween
var _broadcast: PanelContainer
var _broadcast_text: Label
var _broadcast_tween: Tween
var _pause_button: Button
var _pause_layer: Control
var _card_layer: Control
var _card_done: Callable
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
	show_hint("%s can't follow you here, so they'll wait. Press %s to go back for them." % [character_name, key], 4.5)


func _enter_tree() -> void:
	add_to_group("hud")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var touch := get_node_or_null("TouchControls")
	if touch:
		touch.process_mode = Node.PROCESS_MODE_PAUSABLE

	_who = _make_label(34)
	_who.position = Vector2(28, 20)

	_pause_button = UiStyle.button("II", UiStyle.MUTED, UiStyle.TEXT, toggle_pause, Vector2(76, 64), 26)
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

	_build_broadcast()


func _unhandled_input(event: InputEvent) -> void:
	if _card_layer and (event.is_action_pressed("jump") or event.is_action_pressed("ui_accept")):
		_close_card()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu") and not _complete and _card_layer == null:
		toggle_pause()
		get_viewport().set_input_as_handled()


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	var settings := LabelSettings.new()
	settings.font = UiStyle.font()
	settings.font_size = font_size
	settings.font_color = UiStyle.TEXT
	settings.outline_size = 12
	settings.outline_color = Palette.INK
	label.label_settings = settings
	add_child(label)
	return label


func set_active_character(character_name: String, color: Color) -> void:
	_who.text = character_name.to_upper()
	_who.label_settings.font_color = color


func set_gears(count: int, total: int) -> void:
	_gears.text = "GEARS  %d / %d" % [count, total]
	if count > 0:
		_gears.pivot_offset = Vector2(_gears.size.x, _gears.size.y * 0.5)
		_gears.scale = Vector2(1.35, 1.35)
		_gears.modulate = Palette.BRASS.lightened(0.3)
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


## The Barker cutting in over the fair's channel: a banner along the bottom.
func show_broadcast(text: String, duration: float = 5.0) -> void:
	_broadcast_text.text = text
	if _broadcast_tween:
		_broadcast_tween.kill()
	_broadcast_tween = create_tween()
	_broadcast_tween.tween_property(_broadcast, "modulate:a", 1.0, 0.25)
	_broadcast_tween.tween_interval(duration)
	_broadcast_tween.tween_property(_broadcast, "modulate:a", 0.0, 0.5)
	Sfx.play("broadcast", 1.0, 0.0, 0.0)
	Music.duck(duration, 6.0)
	broadcast_started.emit(duration)


func _build_broadcast() -> void:
	_broadcast = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiStyle.CARD, 0.92)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	sb.set_border_width_all(2)
	sb.border_color = UiStyle.TRIM
	_broadcast.add_theme_stylebox_override("panel", sb)
	_broadcast.anchor_left = 0.22
	_broadcast.anchor_right = 0.78
	_broadcast.anchor_top = 1.0
	_broadcast.anchor_bottom = 1.0
	_broadcast.offset_bottom = -30
	_broadcast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_broadcast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_broadcast.modulate.a = 0.0
	add_child(_broadcast)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_broadcast.add_child(col)
	var who := UiStyle.label("THE BARKER", 20, UiStyle.PRIMARY)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(who)
	_broadcast_text = UiStyle.label("", 25)
	_broadcast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_broadcast_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_broadcast_text)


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

	col.add_child(UiStyle.label("PAUSED", 52, UiStyle.TRIM))
	col.add_child(_volume_row("Music", Settings.music_volume, Settings.set_music_volume, UiStyle.SECONDARY))
	col.add_child(_volume_row("Sounds", Settings.sfx_volume, _on_sfx_volume, UiStyle.SECONDARY))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	col.add_child(grid)
	grid.add_child(UiStyle.button("Resume", UiStyle.PRIMARY, UiStyle.INK, _close_pause))
	grid.add_child(UiStyle.button("Restart", UiStyle.SECONDARY, UiStyle.TEXT, func() -> void:
		get_tree().paused = false
		play_again_pressed.emit()
	))
	grid.add_child(UiStyle.button("Levels", UiStyle.SECONDARY, UiStyle.TEXT, func() -> void:
		get_tree().paused = false
		levels_pressed.emit()
	))
	grid.add_child(UiStyle.button("Title screen", UiStyle.MUTED, UiStyle.TEXT, func() -> void:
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


# --- Story cards -------------------------------------------------------------------

## A paused card with a title, a paragraph and an optional tip under it: a
## level's intro, or a part Bud has found. `on_done` runs when it's closed.
func show_card(title: String, story_text: String, tip_text: String, on_done: Callable, button_text: String = "Go") -> void:
	_card_done = on_done
	get_tree().paused = true
	_set_touch_visible(false)
	_pause_button.visible = false
	var parts := UiStyle.overlay(self)
	_card_layer = parts[0]
	var card: PanelContainer = parts[1]
	var col: VBoxContainer = parts[2]
	card.custom_minimum_size.x = 640
	col.add_child(UiStyle.label(title.to_upper(), 50, UiStyle.TRIM))
	var story := UiStyle.label(story_text, 26)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size.x = 560
	col.add_child(story)
	if not tip_text.is_empty():
		var tip := UiStyle.label(tip_text, 22, UiStyle.DIM)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size.x = 560
		col.add_child(tip)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	row.add_child(UiStyle.button(button_text, UiStyle.PRIMARY, UiStyle.INK, _close_card, Vector2(260, 76), 32))
	UiStyle.pop_in(card, _card_layer)


func _close_card() -> void:
	if _card_layer == null:
		return
	_card_layer.queue_free()
	_card_layer = null
	_pause_button.visible = true
	_set_touch_visible(true)
	get_tree().paused = false
	if _card_done.is_valid():
		_card_done.call()
	card_closed.emit()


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

	col.add_child(UiStyle.label("LEVEL COMPLETE", 52, UiStyle.TRIM))
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 12)
	col.add_child(star_row)
	var star_icons: Array[StarIcon] = []
	for i in 3:
		var s := StarIcon.new(72.0, Palette.BRASS.lightened(0.15) if i < stars else UiStyle.MUTED)
		s.scale = Vector2.ZERO
		star_row.add_child(s)
		star_icons.append(s)
	col.add_child(UiStyle.label("Gears found: %d / %d" % [gear_count, total], 30))
	var verdict := "Every gear found. Bud's tail hasn't stopped going." if stars == 3 else "Bud's sure there are more out there."
	col.add_child(UiStyle.label(verdict, 24, UiStyle.DIM))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	if not next_level_name.is_empty():
		row.add_child(UiStyle.button("Next level", UiStyle.PRIMARY, UiStyle.INK, next_level_pressed.emit))
		row.add_child(UiStyle.button("Play again", UiStyle.SECONDARY, UiStyle.TEXT, play_again_pressed.emit, Vector2(200, 72)))
	else:
		row.add_child(UiStyle.button("Play again", UiStyle.PRIMARY, UiStyle.INK, play_again_pressed.emit))
	row.add_child(UiStyle.button("Levels", UiStyle.MUTED, UiStyle.TEXT, levels_pressed.emit, Vector2(180, 72)))
	if not next_level_name.is_empty():
		var unlocked := UiStyle.label("Up next: %s" % next_level_name, 22, UiStyle.DIM)
		col.add_child(unlocked)

	var tw := UiStyle.pop_in(card, shade)
	for i in star_icons.size():
		var s := star_icons[i]
		tw.tween_callback(func() -> void:
			s.pivot_offset = s.size * 0.5
			if i < stars:
				Sfx.play("click", 1.0 + i * 0.25, 0.0, 0.0)
		).set_delay(0.45 + i * 0.25)
		tw.tween_property(s, "scale", Vector2.ONE, 0.4).set_delay(0.45 + i * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
