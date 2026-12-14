extends Node3D
## "Make Your Hero!" screen. The boy and Bud stand on a little stage on the
## left; the panel on the right edits PlayerProfile live. Drag the stage to
## spin the boy round.

const GAME_SCENE := "res://scenes/main.tscn"
const PANEL_WIDTH := 540.0
const VIEW_DISTANCE := 3.6

const SKIN_TONES: Array[Color] = [
	Color(1.0, 0.88, 0.78), Color(0.98, 0.8, 0.65), Color(0.92, 0.7, 0.53),
	Color(0.8, 0.57, 0.4), Color(0.65, 0.43, 0.28), Color(0.5, 0.32, 0.2),
	Color(0.36, 0.23, 0.15),
]
const HAIR_COLORS: Array[Color] = [
	Color(0.12, 0.1, 0.1), Color(0.3, 0.18, 0.1), Color(0.45, 0.28, 0.15),
	Color(0.65, 0.25, 0.12), Color(0.92, 0.48, 0.2), Color(0.96, 0.8, 0.45),
	Color(0.95, 0.93, 0.86), Color(0.35, 0.55, 1.0), Color(1.0, 0.5, 0.75),
	Color(0.4, 0.85, 0.45),
]
const EYE_COLORS: Array[Color] = [
	Color(0.4, 0.25, 0.12), Color(0.15, 0.1, 0.08), Color(0.55, 0.45, 0.2),
	Color(0.25, 0.6, 0.35), Color(0.25, 0.45, 0.75), Color(0.5, 0.55, 0.62),
]
const CLOTHES_COLORS: Array[Color] = [
	Color(1.0, 0.35, 0.32), Color(1.0, 0.6, 0.2), Color(1.0, 0.85, 0.25),
	Color(0.4, 0.85, 0.4), Color(0.25, 0.8, 0.75), Color(0.25, 0.55, 1.0),
	Color(0.6, 0.45, 1.0), Color(1.0, 0.55, 0.75), Color(0.97, 0.97, 1.0),
	Color(0.6, 0.62, 0.68), Color(0.25, 0.27, 0.5), Color(0.2, 0.2, 0.24),
]
const BUD_COLORS: Array[Color] = [
	Color(1.0, 0.6, 0.2), Color(1.0, 0.35, 0.32), Color(1.0, 0.85, 0.25),
	Color(0.4, 0.85, 0.4), Color(0.25, 0.8, 0.75), Color(0.25, 0.55, 1.0),
	Color(0.6, 0.45, 1.0), Color(1.0, 0.55, 0.75),
]
const HAIR_STYLE_NAMES := ["Mop", "Spiky", "Buzz", "Curly"]

const INK := Color(0.32, 0.24, 0.55)
const PURPLE := Color(0.6, 0.45, 1.0)
const SUNNY := Color(1.0, 0.82, 0.3)

@onready var boy: Boy = $Boy
@onready var bud: Bud = $Bud
@onready var camera: Camera3D = $Camera3D

var _look: BoyAppearance
var _swatches := {}  # property name -> Array of [Button, Color]
var _style_buttons: Array[Button] = []
var _name_edit: LineEdit
var _boy_yaw := 0.0
var _spin_velocity := 0.0
var _leaving := false


func _ready() -> void:
	Music.play("menu")
	_look = PlayerProfile.appearance
	boy.apply_appearance(_look)
	bud.accent_color = PlayerProfile.bud_color
	bud.rebuild_visual()
	boy.set_facing(_boy_yaw)
	bud.set_facing(-0.6)
	_build_ui()
	_refresh_selection()
	get_viewport().size_changed.connect(_update_camera_offset)
	_update_camera_offset()


func _physics_process(delta: float) -> void:
	_boy_yaw += _spin_velocity * delta
	_spin_velocity = lerpf(_spin_velocity, 0.0, 1.0 - exp(-4.0 * delta))
	boy.set_facing(_boy_yaw)


func _unhandled_input(event: InputEvent) -> void:
	var drag_x := 0.0
	var pos := Vector2.ZERO
	if event is InputEventScreenDrag:
		drag_x = (event as InputEventScreenDrag).relative.x
		pos = (event as InputEventScreenDrag).position
	elif event is InputEventMouseMotion and not DisplayServer.is_touchscreen_available():
		var motion := event as InputEventMouseMotion
		if not (motion.button_mask & MOUSE_BUTTON_MASK_LEFT):
			return
		drag_x = motion.relative.x
		pos = motion.position
	else:
		return
	if pos.x > get_viewport().get_visible_rect().size.x - PANEL_WIDTH - 40.0:
		return
	_boy_yaw += drag_x * 0.012
	_spin_velocity = drag_x * 0.6


func _update_camera_offset() -> void:
	# Shift the view so the characters sit in the middle of the space left of the panel.
	var vp := get_viewport().get_visible_rect().size
	var world_height := 2.0 * VIEW_DISTANCE * tan(deg_to_rad(camera.fov) * 0.5)
	camera.h_offset = (PANEL_WIDTH + 40.0) * 0.5 * world_height / vp.y


# --- Choices -------------------------------------------------------------------

func _current_color(property: String) -> Color:
	if property == "bud_color":
		return PlayerProfile.bud_color
	return _look.get(property)


func _on_swatch(property: String, color: Color) -> void:
	if property == "bud_color":
		PlayerProfile.bud_color = color
		bud.accent_color = color
		bud.rebuild_visual()
		bud.celebrate()
		Sfx.play("bark", 1.0, -4.0, 0.1)
	else:
		_look.set(property, color)
		boy.rebuild_visual()
		boy.pop()
		Sfx.play("pop", 1.2, -6.0, 0.15)
		Fx.sparkle(boy, boy.global_position + Vector3.UP * 0.8, color, 8)
	_refresh_selection()


func _on_hair_style(style: int) -> void:
	_look.hair_style = style as BoyAppearance.HairStyle
	boy.rebuild_visual()
	boy.pop()
	Sfx.play("click", 1.0, -4.0, 0.1)
	Fx.sparkle(boy, boy.global_position + Vector3.UP * 1.4, _look.hair_color, 10)
	_refresh_selection()


func _on_name_changed(text: String) -> void:
	PlayerProfile.player_name = text


func _on_surprise() -> void:
	_look.skin_color = SKIN_TONES.pick_random()
	_look.hair_color = HAIR_COLORS.pick_random()
	_look.hair_style = (randi() % HAIR_STYLE_NAMES.size()) as BoyAppearance.HairStyle
	_look.eye_color = EYE_COLORS.pick_random()
	_look.shirt_color = CLOTHES_COLORS.pick_random()
	_look.pants_color = CLOTHES_COLORS.pick_random()
	_look.shoe_color = CLOTHES_COLORS.pick_random()
	_look.accent_color = CLOTHES_COLORS.pick_random()
	PlayerProfile.bud_color = BUD_COLORS.pick_random()
	bud.accent_color = PlayerProfile.bud_color
	boy.rebuild_visual()
	bud.rebuild_visual()
	boy.celebrate()
	bud.celebrate()
	Sfx.play("swap")
	Fx.confetti(boy, boy.global_position + Vector3.UP * 0.5, 30)
	_refresh_selection()


func _on_go() -> void:
	if _leaving:
		return
	_leaving = true
	PlayerProfile.save_profile()
	boy.celebrate()
	bud.celebrate()
	Sfx.play("cheer", 1.0, 0.0, 0.0)
	Fx.confetti(boy, boy.global_position + Vector3.UP * 0.5, 50)
	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file(GAME_SCENE)


# --- UI ------------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	layer.add_child(root)

	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -PANEL_WIDTH - 20.0
	panel.offset_right = -20.0
	panel.offset_top = 20.0
	panel.offset_bottom = -20.0
	root.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var title := Label.new()
	title.text = "Make Your Hero!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", PURPLE)
	column.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	var sections := VBoxContainer.new()
	sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sections.add_theme_constant_override("separation", 10)
	scroll.add_child(sections)

	_add_heading(sections, "Your name")
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Type your name"
	_name_edit.max_length = 12
	_name_edit.text = PlayerProfile.player_name
	_name_edit.custom_minimum_size.y = 56
	_name_edit.text_changed.connect(_on_name_changed)
	sections.add_child(_name_edit)

	_add_heading(sections, "Hair style")
	var styles := HFlowContainer.new()
	styles.add_theme_constant_override("h_separation", 10)
	styles.add_theme_constant_override("v_separation", 10)
	sections.add_child(styles)
	for i in HAIR_STYLE_NAMES.size():
		var b := Button.new()
		b.text = HAIR_STYLE_NAMES[i]
		b.custom_minimum_size = Vector2(110, 56)
		b.pressed.connect(_on_hair_style.bind(i))
		styles.add_child(b)
		_style_buttons.append(b)

	_add_swatch_section(sections, "Skin", "skin_color", SKIN_TONES)
	_add_swatch_section(sections, "Hair colour", "hair_color", HAIR_COLORS)
	_add_swatch_section(sections, "Eyes", "eye_color", EYE_COLORS)
	_add_swatch_section(sections, "Shirt", "shirt_color", CLOTHES_COLORS)
	_add_swatch_section(sections, "Trousers", "pants_color", CLOTHES_COLORS)
	_add_swatch_section(sections, "Shoes", "shoe_color", CLOTHES_COLORS)
	_add_swatch_section(sections, "Backpack & badge", "accent_color", CLOTHES_COLORS)
	_add_swatch_section(sections, "Bud's colour", "bud_color", BUD_COLORS)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	var surprise := Button.new()
	surprise.text = "Surprise me!"
	surprise.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surprise.custom_minimum_size.y = 70
	surprise.pressed.connect(_on_surprise)
	buttons.add_child(surprise)
	var go := Button.new()
	go.text = "Let's go!"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size.y = 70
	go.add_theme_font_size_override("font_size", 30)
	_style_button(go, SUNNY, INK)
	go.pressed.connect(_on_go)
	buttons.add_child(go)

	var tip := Label.new()
	tip.text = "Drag here to spin around"
	tip.add_theme_color_override("font_color", Color.WHITE)
	tip.add_theme_color_override("font_outline_color", INK)
	tip.add_theme_constant_override("outline_size", 10)
	tip.position = Vector2(30, 24)
	root.add_child(tip)


func _add_heading(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	parent.add_child(label)


func _add_swatch_section(parent: Control, heading: String, property: String, colors: Array[Color]) -> void:
	_add_heading(parent, heading)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	parent.add_child(flow)
	var entries: Array = []
	for color in colors:
		var b := Button.new()
		b.custom_minimum_size = Vector2(56, 56)
		b.pressed.connect(_on_swatch.bind(property, color))
		flow.add_child(b)
		entries.append([b, color])
	_swatches[property] = entries


func _refresh_selection() -> void:
	for property: String in _swatches:
		var current := _current_color(property)
		for entry: Array in _swatches[property]:
			var b: Button = entry[0]
			var c: Color = entry[1]
			_style_swatch(b, c, c.is_equal_approx(current))
	for i in _style_buttons.size():
		if i == int(_look.hair_style):
			_style_button(_style_buttons[i], SUNNY, INK)
		else:
			_style_button(_style_buttons[i], PURPLE, Color.WHITE)


func _style_swatch(b: Button, color: Color, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(28)
	sb.set_border_width_all(6 if selected else 2)
	sb.border_color = INK if selected else Color(0.85, 0.82, 0.95)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, sb)


func _style_button(b: Button, bg: Color, text_color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(12)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.15)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.15)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, text_color)


func _make_theme() -> Theme:
	var t := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Arial Rounded MT Bold", "Avenir Next", "Helvetica Neue", "sans-serif"])
	font.font_weight = 800
	t.default_font = font
	t.default_font_size = 24

	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(1, 1, 1, 0.94)
	panel.set_corner_radius_all(30)
	panel.set_content_margin_all(22)
	panel.shadow_color = Color(0.3, 0.2, 0.5, 0.25)
	panel.shadow_size = 10
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_color("font_color", "Label", INK)

	var button := StyleBoxFlat.new()
	button.bg_color = PURPLE
	button.set_corner_radius_all(22)
	button.set_content_margin_all(12)
	t.set_stylebox("normal", "Button", button)
	var hover := button.duplicate() as StyleBoxFlat
	hover.bg_color = PURPLE.lightened(0.15)
	t.set_stylebox("hover", "Button", hover)
	var pressed := button.duplicate() as StyleBoxFlat
	pressed.bg_color = PURPLE.darkened(0.15)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color.WHITE)

	var field := StyleBoxFlat.new()
	field.bg_color = Color(0.95, 0.93, 1.0)
	field.set_corner_radius_all(16)
	field.set_border_width_all(3)
	field.border_color = Color(0.75, 0.65, 1.0)
	field.set_content_margin_all(12)
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", field)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.45))
	return t
