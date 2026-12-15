class_name UiStyle
extends RefCounted
## Shared look for menus: a condensed bold font, dark indigo cards edged in
## brass, signal-orange and teal buttons, and big touch-friendly sliders.

## Text on light buttons.
const INK := Palette.INK
## Text on dark cards.
const TEXT := Palette.CREAM
## Secondary text on dark cards.
const DIM := Color(0.66, 0.62, 0.74)
## Main action.
const PRIMARY := Palette.SIGNAL
## Other actions.
const SECONDARY := Palette.TEAL
## Back, cancel and anything locked.
const MUTED := Color(0.27, 0.25, 0.38)
const CARD := Palette.NIGHT
const TRIM := Palette.BRASS

static var _font: SystemFont
static var _grabber: Texture2D


## Condensed bold, from whichever of these the device has: Avenir Next
## Condensed on iPad and Mac, Bahnschrift on Windows, Roboto Condensed on
## Android.
static func font() -> SystemFont:
	if _font == null:
		_font = SystemFont.new()
		_font.font_names = PackedStringArray(["Avenir Next Condensed", "Bahnschrift", "Roboto Condensed", "Futura", "Arial Narrow", "sans-serif"])
		_font.font_weight = 700
		_font.font_stretch = 75
	return _font


static func label(text: String, size: int, color: Color = TEXT, outline: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", 12)
	return l


static func button(text: String, bg: Color, fg: Color, on_press: Callable,
		min_size: Vector2 = Vector2(220, 72), font_size: int = 28) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, fg)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	sb.border_width_bottom = 5
	sb.border_color = bg.darkened(0.35)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.12)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.1)
	pressed.border_width_bottom = 1
	pressed.content_margin_top = 16
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		on_press.call()
	)
	return b


static func card() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(CARD, 0.96)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(34)
	sb.set_border_width_all(3)
	sb.border_color = TRIM
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 18
	p.add_theme_stylebox_override("panel", sb)
	return p


static func slider(value: float, on_change: Callable, color: Color = SECONDARY) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(300, 52)
	s.focus_mode = Control.FOCUS_NONE
	var track := StyleBoxFlat.new()
	track.bg_color = MUTED
	track.set_corner_radius_all(8)
	track.content_margin_top = 10
	track.content_margin_bottom = 10
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = color
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var g := _grabber_texture()
	s.add_theme_icon_override("grabber", g)
	s.add_theme_icon_override("grabber_highlight", g)
	s.value_changed.connect(on_change)
	return s


## Full-screen dim layer with a centred card inside it.
static func overlay(parent: Node) -> Array:
	var shade := ColorRect.new()
	shade.color = Color(Palette.INK, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var c := card()
	center.add_child(c)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	c.add_child(col)
	return [shade, c, col]


## Brings a card in with a quick grow and fade.
static func pop_in(node: Control, shade: ColorRect) -> Tween:
	node.pivot_offset = node.get_combined_minimum_size() * 0.5
	node.scale = Vector2(0.88, 0.88)
	node.modulate.a = 0.0
	var tw := node.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(shade, "color:a", 0.55, 0.3)
	tw.tween_property(node, "modulate:a", 1.0, 0.2)
	tw.tween_property(node, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tw


static func _grabber_texture() -> Texture2D:
	if _grabber == null:
		var tex := GradientTexture2D.new()
		tex.width = 44
		tex.height = 44
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.62, 0.72, 0.9, 1.0])
		g.colors = PackedColorArray([TEXT, TEXT, INK, INK, Color(INK, 0.0)])
		tex.gradient = g
		_grabber = tex
	return _grabber
