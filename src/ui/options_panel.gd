class_name OptionsPanel
extends MenuPanel
## Display, sound and key binding options.

const ACTION_LABELS: Dictionary[StringName, String] = {
	&"move_left": "LEFT",
	&"move_right": "RIGHT",
	&"move_up": "UP / CLIMB",
	&"move_down": "DOWN / CLIMB",
	&"jump": "JUMP",
	&"hammer": "USE HAMMER",
}
const KEY_WIDTH := 84
const HINT := "ENTER: CHANGE KEY   DELETE: CLEAR KEY"

var _key_buttons: Dictionary[StringName, Array] = {}
var _waiting_action := &""
var _waiting_slot := 0

@onready var _fullscreen: CheckButton = %Fullscreen
@onready var _music: HSlider = %Music
@onready var _sfx: HSlider = %SfxVolume
@onready var _zoom: HSlider = %Zoom
@onready var _zoom_label: Label = %ZoomLabel
## Each on-off option's button, by the name of the setting it changes.
@onready var _switches: Dictionary[StringName, CheckButton] = {
	&"easy_mode": %Easy,
	&"hints": %Hints,
	&"shake": %Shake,
	&"vibration": %Vibration,
}
@onready var _keys: GridContainer = %Keys
@onready var _hint: Label = %Hint


func _ready() -> void:
	super()
	_build_key_grid()
	if OS.has_feature("macos"):
		_fullscreen.text = "FULL SCREEN"
	_fullscreen.toggled.connect(func(on: bool) -> void: Settings.fullscreen = on)
	_music.value_changed.connect(func(value: float) -> void: Settings.music_volume = value)
	_sfx.value_changed.connect(_on_sfx_changed)
	_zoom.value_changed.connect(_on_zoom_changed)
	for setting in _switches:
		_switches[setting].toggled.connect(_on_switch_toggled.bind(setting))
	Settings.fullscreen_changed.connect(_fullscreen.set_pressed_no_signal)
	var reset: Button = %Reset
	reset.pressed.connect(_on_reset_pressed)
	var back: Button = %Back
	back.pressed.connect(close)
	closed.connect(_on_closed)
	var zoom_row: Control = %ZoomRow
	zoom_row.visible = Device.is_phone
	if Device.is_phone:
		_adapt_to_phone(reset)


## Captures the next key press while a binding is being changed.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _waiting_action != &"":
		get_viewport().set_input_as_handled()
		_finish_capture(key.physical_keycode)
	elif key.keycode == KEY_DELETE and _clear_focused():
		get_viewport().set_input_as_handled()


func _opened() -> void:
	_fullscreen.set_pressed_no_signal(Settings.fullscreen)
	_music.set_value_no_signal(Settings.music_volume)
	_sfx.set_value_no_signal(Settings.sfx_volume)
	_zoom.set_value_no_signal(Settings.zoom)
	_show_zoom()
	for setting in _switches:
		var is_on: bool = Settings.get(setting)
		_switches[setting].set_pressed_no_signal(is_on)
	_hint.text = HINT
	_refresh_keys()
	if Device.is_phone:
		_music.grab_focus()
	else:
		_fullscreen.grab_focus()


## A phone has no keys to change, and sliders need to be easier to grab.
func _adapt_to_phone(reset: Button) -> void:
	for control: Control in [_fullscreen, _keys, _hint, reset]:
		control.hide()
	for slider: HSlider in [_music, _sfx, _zoom]:
		slider.custom_minimum_size.y = 32
	# Fits the longest value, so that the slider stays put while it is dragged.
	_zoom_label.custom_minimum_size.x = 130


func _build_key_grid() -> void:
	for action in KeyBindings.ACTIONS:
		var label := Label.new()
		label.text = ACTION_LABELS[action]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_keys.add_child(label)
		var buttons: Array[Button] = []
		for slot in KeyBindings.SLOTS:
			var button := Button.new()
			button.custom_minimum_size.x = KEY_WIDTH
			button.pressed.connect(_begin_capture.bind(action, slot))
			_keys.add_child(button)
			buttons.append(button)
		_key_buttons[action] = buttons


func _button(action: StringName, slot: int) -> Button:
	return _key_buttons[action][slot]


func _refresh_keys() -> void:
	for action in KeyBindings.ACTIONS:
		for slot in KeyBindings.SLOTS:
			var key := InputBindings.bindings.key_for(action, slot)
			_button(action, slot).text = InputBindings.key_label(key)


func _begin_capture(action: StringName, slot: int) -> void:
	_waiting_action = action
	_waiting_slot = slot
	_button(action, slot).text = "..."
	_hint.text = "PRESS A KEY FOR %s, OR ESCAPE" % ACTION_LABELS[action]


func _finish_capture(key: Key) -> void:
	var action := _waiting_action
	_waiting_action = &""
	_hint.text = HINT
	if key != KEY_ESCAPE:
		var user := InputBindings.bindings.action_using(key)
		if InputBindings.bindings.assign(action, _waiting_slot, key):
			InputBindings.commit()
		elif user != &"":
			_hint.text = "ALREADY USED FOR %s" % ACTION_LABELS[user]
		else:
			_hint.text = "THAT KEY CANNOT BE USED"
	_refresh_keys()


func _clear_focused() -> bool:
	for action in KeyBindings.ACTIONS:
		for slot in KeyBindings.SLOTS:
			if not _button(action, slot).has_focus():
				continue
			if InputBindings.bindings.clear(action, slot):
				InputBindings.commit()
				_refresh_keys()
			else:
				_hint.text = "EACH ACTION NEEDS A KEY"
			return true
	return false


func _on_sfx_changed(value: float) -> void:
	Settings.sfx_volume = value
	Sfx.play(&"score")


## Shows what turning shaking or vibration on feels like.
func _on_switch_toggled(is_on: bool, setting: StringName) -> void:
	Settings.set(setting, is_on)
	if is_on and setting in [&"shake", &"vibration"]:
		Feedback.smash()


func _on_zoom_changed(value: float) -> void:
	Settings.zoom = value
	_show_zoom()


func _show_zoom() -> void:
	_zoom_label.text = "ZOOM %sX" % String.num(Settings.zoom, 2)


func _on_reset_pressed() -> void:
	InputBindings.bindings.reset()
	InputBindings.commit()
	_hint.text = "DEFAULT KEYS RESTORED"
	_refresh_keys()


func _on_closed() -> void:
	Settings.save()
