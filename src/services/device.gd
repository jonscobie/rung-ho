extends Node
## Autoload. Knows whether this is a phone and whether the player is using touch.
## Run with `-- --phone` to preview the phone version on a computer, using the mouse.

signal touch_changed(is_used: bool)

const PREVIEW_ARGUMENT := "--phone"
const STICK_THRESHOLD := 0.5
## Text size and the space above and below a button's text.
const COMPUTER_MENU := Vector2i(8, 3)
const PHONE_MENU := Vector2i(16, 8)

## Phones get wide screens, larger menus and no level editor.
var is_phone := false:
	set = set_is_phone
## True from the first touch until a key or gamepad is used.
var uses_touch := false:
	set = set_uses_touch
var _is_going_back := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var is_preview := OS.get_cmdline_user_args().has(PREVIEW_ARGUMENT)
	Input.emulate_touch_from_mouse = is_preview
	if is_preview or OS.has_feature("mobile"):
		is_phone = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var stick := event as InputEventJoypadMotion
	if event is InputEventScreenTouch:
		uses_touch = true
	elif key != null:
		# Android also reports its back gesture as a key.
		if key.keycode != KEY_BACK and not _is_going_back:
			uses_touch = false
	elif event is InputEventJoypadButton:
		uses_touch = false
	elif stick != null and absf(stick.axis_value) > STICK_THRESHOLD:
		uses_touch = false


func set_is_phone(value: bool) -> void:
	is_phone = value
	uses_touch = value
	get_window().content_scale_aspect = (
		Window.CONTENT_SCALE_ASPECT_EXPAND if value else Window.CONTENT_SCALE_ASPECT_KEEP
	)
	# Phones come in many sizes, so the game fills the height of the screen at any scale.
	# Drawing at the screen's own resolution keeps the pixels sharp.
	get_window().content_scale_stretch = (
		Window.CONTENT_SCALE_STRETCH_FRACTIONAL if value else Window.CONTENT_SCALE_STRETCH_INTEGER
	)
	get_window().content_scale_mode = (
		Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if value else Window.CONTENT_SCALE_MODE_VIEWPORT
	)
	_size_menus(PHONE_MENU if value else COMPUTER_MENU)


func set_uses_touch(value: bool) -> void:
	if value == uses_touch:
		return
	uses_touch = value
	touch_changed.emit(value)


## Space to leave at the left (x) and right (y) for a camera cutout, in game pixels.
func side_insets() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var width := get_window().size.x
	var to_game := get_window().get_visible_rect().size.x / width
	return Vector2(maxf(0.0, safe.position.x), maxf(0.0, width - safe.end.x)) * to_game


## Android's back gesture does whatever Escape does.
func _go_back() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	_is_going_back = true
	get_window().push_input(event)
	_is_going_back = false


func _size_menus(menu: Vector2i) -> void:
	var theme := ThemeDB.get_project_theme()
	theme.default_font_size = menu.x
	for style_name: StringName in [&"normal", &"hover", &"pressed"]:
		var style := theme.get_stylebox(style_name, &"Button")
		style.content_margin_top = menu.y
		style.content_margin_bottom = menu.y
