class_name GameHUD
extends CanvasLayer
## Shows who you're playing as, the gear count, and pop-up hints.

signal change_look_pressed
signal play_again_pressed

var _who: Label
var _gears: Label
var _hint: Label
var _hint_tween: Tween
var _font: SystemFont


func _enter_tree() -> void:
	add_to_group("hud")


func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Arial Rounded MT Bold", "Avenir Next", "Helvetica Neue", "sans-serif"])
	_font.font_weight = 800

	_who = _make_label(34)
	_who.position = Vector2(28, 20)

	var look_button := Button.new()
	look_button.text = "Change look"
	look_button.position = Vector2(28, 76)
	look_button.focus_mode = Control.FOCUS_NONE
	look_button.add_theme_font_override("font", _font)
	look_button.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.6, 0.45, 1.0, 0.85)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(10)
	look_button.add_theme_stylebox_override("normal", sb)
	look_button.add_theme_stylebox_override("hover", sb)
	look_button.add_theme_stylebox_override("pressed", sb)
	look_button.pressed.connect(change_look_pressed.emit)
	add_child(look_button)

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


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	var settings := LabelSettings.new()
	settings.font = _font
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


func show_level_complete(gear_count: int, total: int) -> void:
	# Hide touch controls so they don't swallow taps on the card.
	var touch := get_node_or_null("TouchControls")
	if touch:
		touch.visible = false
	for action in ["move_left", "move_right", "move_forward", "move_back", "jump"]:
		Input.action_release(action)

	var ink := Color(0.32, 0.24, 0.55)
	var shade := ColorRect.new()
	shade.color = Color(0.25, 0.15, 0.45, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)

	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.96)
	sb.set_corner_radius_all(36)
	sb.set_content_margin_all(36)
	sb.shadow_color = Color(0.3, 0.2, 0.5, 0.3)
	sb.shadow_size = 14
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	card.add_child(col)

	var title := _card_label("Level Complete!", 52, Color(0.6, 0.45, 1.0))
	col.add_child(title)
	var ratio := float(gear_count) / maxf(total, 1)
	var stars := 3 if ratio >= 1.0 else (2 if ratio >= 0.6 else 1)
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 12)
	col.add_child(star_row)
	var star_labels: Array[Label] = []
	for i in 3:
		var s := _card_label("★", 72, Color(1.0, 0.8, 0.25) if i < stars else Color(0.85, 0.83, 0.92))
		s.scale = Vector2.ZERO
		star_row.add_child(s)
		star_labels.append(s)
	col.add_child(_card_label("Gears found: %d / %d" % [gear_count, total], 30, ink))
	var cheer := "Bud thinks you're AMAZING!" if stars == 3 else "Bud wants to find the rest with you!"
	col.add_child(_card_label(cheer, 24, ink))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	row.add_child(_card_button("Play again", Color(1.0, 0.82, 0.3), ink, play_again_pressed.emit))
	row.add_child(_card_button("Change look", Color(0.6, 0.45, 1.0), Color.WHITE, change_look_pressed.emit))

	# Pop in.
	card.pivot_offset = card.get_combined_minimum_size() * 0.5
	card.scale = Vector2(0.3, 0.3)
	card.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(shade, "color:a", 0.35, 0.4)
	tw.tween_property(card, "modulate:a", 1.0, 0.25)
	tw.tween_property(card, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in star_labels.size():
		var s := star_labels[i]
		tw.tween_callback(func() -> void:
			s.pivot_offset = s.size * 0.5
			if i < stars:
				Sfx.play("click", 1.0 + i * 0.25, 0.0, 0.0)
		).set_delay(0.45 + i * 0.25)
		tw.tween_property(s, "scale", Vector2.ONE, 0.4).set_delay(0.45 + i * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _card_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _card_button(text: String, bg: Color, fg: Color, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 72)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 28)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, fg)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(12)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.12)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.12)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		on_press.call()
	)
	return b
