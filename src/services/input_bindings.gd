extends Node
## Autoload. Publishes the key bindings, plus fixed gamepad controls, to Godot's InputMap.

signal changed

const PAUSE := &"pause"
const STICK_DEADZONE := 0.4
const GAMEPAD_BUTTONS: Dictionary[StringName, JoyButton] = {
	&"move_left": JOY_BUTTON_DPAD_LEFT,
	&"move_right": JOY_BUTTON_DPAD_RIGHT,
	&"move_up": JOY_BUTTON_DPAD_UP,
	&"move_down": JOY_BUTTON_DPAD_DOWN,
	&"jump": JOY_BUTTON_A,
	&"hammer": JOY_BUTTON_X,
	&"pause": JOY_BUTTON_START,
}
## Stick axis and direction for each movement action.
const GAMEPAD_AXES: Dictionary[StringName, Vector2i] = {
	&"move_left": Vector2i(JOY_AXIS_LEFT_X, -1),
	&"move_right": Vector2i(JOY_AXIS_LEFT_X, 1),
	&"move_up": Vector2i(JOY_AXIS_LEFT_Y, -1),
	&"move_down": Vector2i(JOY_AXIS_LEFT_Y, 1),
}

var bindings := KeyBindings.new()


func _ready() -> void:
	if not Settings.keys.is_empty():
		bindings.load_dictionary(Settings.keys)
	_apply()


## Applies and saves the current bindings. Call after changing them.
func commit() -> void:
	_apply()
	Settings.keys = bindings.to_dictionary()
	Settings.save()
	changed.emit()


## Label for a key as printed on the user's own keyboard layout.
func key_label(key: Key) -> String:
	if key == KEY_NONE:
		return "-"
	# Neither of these has a keyboard layout to ask about.
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		return OS.get_keycode_string(key)
	var local := DisplayServer.keyboard_get_label_from_physical(key)
	return OS.get_keycode_string(local if local != KEY_NONE else key)


## The fixed keys for full screen. A Mac uses F11 itself, to show the desktop.
func full_screen_text(is_mac := OS.has_feature("macos")) -> String:
	return "OPTION+RETURN" if is_mac else "F11 / ALT+ENTER"


## The player's keys for an action, as printed on their keyboard.
func keys_text(action: StringName, separator: String) -> String:
	var names := PackedStringArray()
	for slot in KeyBindings.SLOTS:
		var key := bindings.key_for(action, slot)
		if key != KEY_NONE:
			names.append(key_label(key).to_upper())
	return separator.join(names)


func _apply() -> void:
	for action in KeyBindings.ACTIONS:
		_reset_action(action)
		for slot in KeyBindings.SLOTS:
			_add_key(action, bindings.key_for(action, slot))
	_reset_action(PAUSE)
	_add_key(PAUSE, KEY_ESCAPE)


func _reset_action(action: StringName) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, STICK_DEADZONE)
	var button := InputEventJoypadButton.new()
	button.device = -1
	button.button_index = GAMEPAD_BUTTONS[action]
	InputMap.action_add_event(action, button)
	if GAMEPAD_AXES.has(action):
		var motion := InputEventJoypadMotion.new()
		motion.device = -1
		motion.axis = GAMEPAD_AXES[action].x as JoyAxis
		motion.axis_value = GAMEPAD_AXES[action].y
		InputMap.action_add_event(action, motion)


func _add_key(action: StringName, key: Key) -> void:
	if key == KEY_NONE:
		return
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)
