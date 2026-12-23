extends Node
## Registers every input action in code so keyboard, gamepad and touch
## all share the same action names. Touch controls press these same actions.


func _enter_tree() -> void:
	_add("move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add("move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add("move_forward", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add("move_back", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add("jump", [_key(KEY_SPACE), _button(JOY_BUTTON_A)])
	_add("switch_character", [_key(KEY_TAB), _key(KEY_C), _button(JOY_BUTTON_Y), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_add("menu", [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])
	_add("ability", [_key(KEY_X), _key(KEY_SHIFT), _button(JOY_BUTTON_X)])
	_add("camera_left", [_key(KEY_Q), _axis(JOY_AXIS_RIGHT_X, -1.0)])
	_add("camera_right", [_key(KEY_E), _axis(JOY_AXIS_RIGHT_X, 1.0)])
	_add("camera_up", [_key(KEY_R), _axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_add("camera_down", [_key(KEY_F), _axis(JOY_AXIS_RIGHT_Y, 1.0)])


## What to call the ability button in a hint: its label on a touchscreen,
## otherwise the keys and pad button.
func ability_key(touch_label: String) -> String:
	return touch_label if DisplayServer.is_touchscreen_available() else "X / Shift / gamepad X"


## The same for the jump button.
func jump_key() -> String:
	return "JUMP" if DisplayServer.is_touchscreen_available() else "Space / gamepad A"


func _add(action: StringName, events: Array, deadzone: float = 0.2) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, deadzone)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.device = -1
	return e


func _button(index: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = index
	e.device = -1
	return e


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	e.device = -1
	return e
