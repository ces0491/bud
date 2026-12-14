extends Control
## On-screen controls for iPad/iPhone. A floating joystick on the left,
## JUMP and SWAP buttons on the right. Drags elsewhere on the right side
## fall through to the camera. They press the same input actions as a gamepad.

@export var force_visible := false
@export var joystick_radius := 90.0

var _joy_index := -1
var _joy_center := Vector2.ZERO
var _joy_knob := Vector2.ZERO
var _jump_index := -1
var _switch_index := -1
var _ability_index := -1
var _ability_label := ""


## Shows a context ability button (e.g. "SNIFF" for Bud). Empty hides it.
func set_ability(label: String) -> void:
	_ability_label = label
	if label.is_empty() and _ability_index != -1:
		_ability_index = -1
		Input.action_release("ability")
	queue_redraw()


func _ability_center() -> Vector2:
	var s := _ui_scale()
	return Vector2(size.x - 130.0 * s, size.y - 310.0 * s)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = force_visible or DisplayServer.is_touchscreen_available()
	resized.connect(queue_redraw)


func _ui_scale() -> float:
	return clampf(size.y / 720.0, 0.8, 1.6)


func _jump_center() -> Vector2:
	var s := _ui_scale()
	return Vector2(size.x - 140.0 * s, size.y - 150.0 * s)


func _jump_radius() -> float:
	return 72.0 * _ui_scale()


func _switch_center() -> Vector2:
	var s := _ui_scale()
	return Vector2(size.x - 290.0 * s, size.y - 95.0 * s)


func _switch_radius() -> float:
	return 50.0 * _ui_scale()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _jump_index == -1 and touch.position.distance_to(_jump_center()) <= _jump_radius() * 1.25:
				_jump_index = touch.index
				Input.action_press("jump")
				_consume()
			elif _switch_index == -1 and touch.position.distance_to(_switch_center()) <= _switch_radius() * 1.25:
				_switch_index = touch.index
				Input.action_press("switch_character")
				_consume()
			elif not _ability_label.is_empty() and _ability_index == -1 and touch.position.distance_to(_ability_center()) <= _switch_radius() * 1.25:
				_ability_index = touch.index
				Input.action_press("ability")
				_consume()
			elif _joy_index == -1 and touch.position.x < size.x * 0.45 and touch.position.y > size.y * 0.25:
				_joy_index = touch.index
				_joy_center = touch.position
				_joy_knob = touch.position
				_consume()
		else:
			if touch.index == _jump_index:
				_jump_index = -1
				Input.action_release("jump")
				_consume()
			elif touch.index == _switch_index:
				_switch_index = -1
				Input.action_release("switch_character")
				_consume()
			elif touch.index == _ability_index:
				_ability_index = -1
				Input.action_release("ability")
				_consume()
			elif touch.index == _joy_index:
				_joy_index = -1
				_set_move(Vector2.ZERO)
				_consume()
		queue_redraw()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_index:
			var r := joystick_radius * _ui_scale()
			var offset := drag.position - _joy_center
			if offset.length() > r:
				# Floating stick: drag the base along with the finger.
				_joy_center = drag.position - offset.normalized() * r
				offset = drag.position - _joy_center
			_joy_knob = drag.position
			_set_move(offset / r)
			_consume()
			queue_redraw()
		elif drag.index == _jump_index or drag.index == _switch_index or drag.index == _ability_index:
			_consume()


func _consume() -> void:
	get_viewport().set_input_as_handled()


func _set_move(v: Vector2) -> void:
	_apply("move_left", -v.x)
	_apply("move_right", v.x)
	_apply("move_forward", -v.y)
	_apply("move_back", v.y)


func _apply(action: StringName, strength: float) -> void:
	if strength > 0.05:
		Input.action_press(action, clampf(strength, 0.0, 1.0))
	else:
		Input.action_release(action)


func _draw() -> void:
	var s := _ui_scale()
	var r := joystick_radius * s
	var active := _joy_index != -1
	var center := _joy_center if active else Vector2(170.0 * s, size.y - 170.0 * s)
	var knob := _joy_knob if active else center
	var alpha := 0.6 if active else 0.3
	draw_circle(center, r, Color(1, 1, 1, alpha * 0.25))
	draw_arc(center, r, 0.0, TAU, 48, Color(1, 1, 1, alpha), 4.0 * s, true)
	draw_circle(knob, r * 0.45, Color(1, 1, 1, alpha + 0.15))

	_draw_button(_jump_center(), _jump_radius(), "JUMP", _jump_index != -1, Color(1.0, 0.5, 0.7))
	_draw_button(_switch_center(), _switch_radius(), "SWAP", _switch_index != -1, Color(0.5, 0.8, 1.0))
	if not _ability_label.is_empty():
		_draw_button(_ability_center(), _switch_radius(), _ability_label, _ability_index != -1, Color(0.35, 0.95, 0.85))


func _draw_button(c: Vector2, r: float, label: String, pressed: bool, color: Color) -> void:
	var s := _ui_scale()
	draw_circle(c, r * (0.92 if pressed else 1.0), Color(color, 0.8 if pressed else 0.5))
	draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.85), 4.0 * s, true)
	var font := get_theme_default_font()
	var font_size := int(24.0 * s)
	draw_string(font, Vector2(c.x - r, c.y + font_size * 0.35), label,
			HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, font_size, Color.WHITE)
