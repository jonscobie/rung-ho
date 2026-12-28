class_name InitialsEntry
extends MenuPanel
## Asks for initials, using the keyboard or up and down on a gamepad.
## Emits closed instead of submitted if the player cancels.

signal submitted(initials: String)

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

var _letters: Array[int] = [0, 0, 0]
var _cursor := 0

@onready var _score: Label = %Score
@onready var _initials: Label = %Initials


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
		_letters[_cursor] = typed
		_cursor = mini(_cursor + 1, _letters.size() - 1)
	elif event.is_action(&"ui_up"):
		_letters[_cursor] = posmod(_letters[_cursor] + 1, LETTERS.length())
	elif event.is_action(&"ui_down"):
		_letters[_cursor] = posmod(_letters[_cursor] - 1, LETTERS.length())
	elif event.is_action(&"ui_left") or event.is_action(&"ui_text_backspace"):
		_cursor = maxi(_cursor - 1, 0)
	elif event.is_action(&"ui_right"):
		_cursor = mini(_cursor + 1, _letters.size() - 1)
	elif event.is_action(&"ui_accept") and not event.is_echo():
		hide()
		submitted.emit(initials())
	else:
		return
	get_viewport().set_input_as_handled()
	_refresh()


func _opened() -> void:
	_cursor = 0
	_refresh()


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
