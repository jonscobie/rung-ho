class_name MenuPanel
extends CenterContainer
## Base for overlay panels: takes focus when opened and gives it back when closed.

signal closed

var _previous_focus: Control


func _ready() -> void:
	hide()


func open() -> void:
	_previous_focus = get_viewport().gui_get_focus_owner()
	show()
	_opened()


func close() -> void:
	if not visible:
		return
	hide()
	if is_instance_valid(_previous_focus) and _previous_focus.is_inside_tree():
		_previous_focus.grab_focus()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Override to refresh content and focus the first control.
func _opened() -> void:
	pass
