class_name InitialsEntry
extends MenuPanel
## Asks for initials, using the keyboard, up and down on a gamepad, or letters to tap.
## Emits closed instead of submitted if the player cancels.

signal submitted(initials: String)

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

var _letters: Array[int] = [0, 0, 0]
var _cursor := 0

@onready var _score: Label = %Score
@onready var _initials: Label = %Initials
@onready var _letter_buttons: GridContainer = %Letters
@onready var _actions: Control = %Actions
@onready var _hint: Label = %Hint


func _ready() -> void:
	super()
	for index in LETTERS.length():
		var button := Button.new()
		button.text = LETTERS[index]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(38, 0)
		button.pressed.connect(_type.bind(index))
		_letter_buttons.add_child(button)
	var delete: Button = %Delete
	delete.pressed.connect(_step_back)
	var skip: Button = %Skip
	skip.pressed.connect(close)
	var save: Button = %Save
	save.pressed.connect(_submit)
	Device.touch_changed.connect(_show_controls)
	_show_controls(Device.uses_touch)


func open(score := 0) -> void:
	_score.text = "SCORE %d" % score
	super.open()


func initials() -> String:
	var text := ""
	for index in _letters:
		text += LETTERS[index]
	return text


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed():
		return
	var typed := LETTERS.find(_typed_character(event))
	if typed >= 0:
		_type(typed)
	elif event.is_action(&"ui_up"):
		_letters[_cursor] = posmod(_letters[_cursor] + 1, LETTERS.length())
	elif event.is_action(&"ui_down"):
		_letters[_cursor] = posmod(_letters[_cursor] - 1, LETTERS.length())
	elif event.is_action(&"ui_left") or event.is_action(&"ui_text_backspace"):
		_step_back()
	elif event.is_action(&"ui_right"):
		_cursor = mini(_cursor + 1, _letters.size() - 1)
	elif event.is_action(&"ui_accept") and not event.is_echo():
		_submit()
	else:
		return
	get_viewport().set_input_as_handled()
	_refresh()


func _opened() -> void:
	_cursor = 0
	_refresh()


func _type(letter: int) -> void:
	_letters[_cursor] = letter
	_cursor = mini(_cursor + 1, _letters.size() - 1)
	_refresh()


func _step_back() -> void:
	_cursor = maxi(_cursor - 1, 0)
	_refresh()


func _submit() -> void:
	hide()
	submitted.emit(initials())


func _show_controls(uses_touch: bool) -> void:
	_letter_buttons.visible = uses_touch
	_actions.visible = uses_touch
	_hint.visible = not uses_touch


func _typed_character(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key == null or key.unicode <= 32:
		return "?"
	return char(key.unicode).to_upper()


func _refresh() -> void:
	var cells := PackedStringArray()
	for index in _letters.size():
		var letter := LETTERS[_letters[index]]
		cells.append("[%s]" % letter if index == _cursor else " %s " % letter)
	_initials.text = "".join(cells)
