class_name GameHUD
extends CanvasLayer
## Shows who you're playing as, the gear count, and pop-up hints.

signal change_look_pressed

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
