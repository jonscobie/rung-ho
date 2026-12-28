class_name HelpPanel
extends MenuPanel
## In-game help, one page at a time.

const ICON_WIDTH := 48
## Text is larger on a phone, and its screen is wider.
const PHONE_WIDTH := 620
const HEADING_COLOR := Color(1, 0.82, 0.25)
## Sizes for artwork that is a small repeating tile.
const TILED: Dictionary[StringName, Vector2] = {
	&"girder": Vector2(32, 6),
	&"belt": Vector2(32, 6),
	&"crumbling": Vector2(32, 6),
	&"ladder": Vector2(10, 20),
	&"ladder_moving": Vector2(10, 20),
}
## Controls that cannot be changed, as action, keys and gamepad.
const FIXED_CONTROLS: Array[Array] = [
	["PAUSE", "ESCAPE", "START"],
	["FULL SCREEN", "F11 / ALT+ENTER", "-"],
]

var _pages: Array[HelpPage] = []
var _shown := 0

@onready var _title: Label = %PageTitle
@onready var _content: VBoxContainer = %Content
@onready var _previous: Button = %Previous
@onready var _next: Button = %Next
@onready var _back: Button = %Back


func _ready() -> void:
	super()
	_previous.pressed.connect(_turn.bind(-1))
	_next.pressed.connect(_turn.bind(1))
	_back.pressed.connect(close)
	if Device.is_phone:
		var panel: Control = $Panel
		panel.custom_minimum_size.x = PHONE_WIDTH
		for button: Button in [_previous, _next]:
			button.custom_minimum_size.x = 56


func _opened() -> void:
	_pages = HelpPage.all(_keys_text(&"hammer", " OR "), Device.is_phone)
	_shown = 0
	_turn(0)
	_next.grab_focus()


func _turn(offset: int) -> void:
	_shown = posmod(_shown + offset, _pages.size())
	var page := _pages[_shown]
	_title.text = "%s  %d/%d" % [page.title, _shown + 1, _pages.size()]
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	if page.lists_controls:
		_content.add_child(_controls())
	for index in page.icons.size():
		_content.add_child(_row(page.icons[index], page.texts[index]))


func _row(icon: StringName, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var cell := CenterContainer.new()
	cell.custom_minimum_size.x = ICON_WIDTH
	cell.add_child(_picture(icon))
	row.add_child(cell)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row


func _picture(icon: StringName) -> TextureRect:
	var strip := Assets.strip(icon)
	var picture := TextureRect.new()
	if TILED.has(icon):
		picture.texture = strip.texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_TILE
		picture.custom_minimum_size = TILED[icon]
	else:
		var size_of_strip := strip.texture.get_size()
		var first_frame := AtlasTexture.new()
		first_frame.atlas = strip.texture
		first_frame.region = Rect2(0, 0, size_of_strip.x / strip.frame_count, size_of_strip.y)
		picture.texture = first_frame
	return picture


func _controls() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("v_separation", 8)
	_add_cells(grid, ["ACTION", "KEYS", "GAMEPAD"], HEADING_COLOR)
	for action in KeyBindings.ACTIONS:
		var gamepad := "STICK / D-PAD"
		if not InputBindings.GAMEPAD_AXES.has(action):
			gamepad = "A" if InputBindings.GAMEPAD_BUTTONS[action] == JOY_BUTTON_A else "X"
		_add_cells(grid, [OptionsPanel.ACTION_LABELS[action], _keys_text(action, " / "), gamepad])
	for control in FIXED_CONTROLS:
		_add_cells(grid, PackedStringArray(control))
	_add_cells(grid, ["CHANGE KEYS IN OPTIONS", "", ""])
	return grid


func _add_cells(grid: GridContainer, texts: PackedStringArray, color := Color.WHITE) -> void:
	for text in texts:
		var label := Label.new()
		label.text = text
		label.add_theme_color_override("font_color", color)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)


## The player's keys for an action, as printed on their keyboard.
func _keys_text(action: StringName, separator: String) -> String:
	var names := PackedStringArray()
	for slot in KeyBindings.SLOTS:
		var key := InputBindings.bindings.key_for(action, slot)
		if key != KEY_NONE:
			names.append(InputBindings.key_label(key).to_upper())
	return separator.join(names)
