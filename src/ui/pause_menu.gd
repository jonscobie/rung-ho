class_name PauseMenu
extends MenuPanel
## Pauses the game while open.

signal quit_requested

@onready var _resume: Button = %Resume
@onready var _options: OptionsPanel = %OptionsPanel
@onready var _help: HelpPanel = %HelpPanel


func _ready() -> void:
	super()
	_resume.pressed.connect(close)
	var options_button: Button = %Options
	options_button.pressed.connect(_options.open)
	var help_button: Button = %Help
	help_button.pressed.connect(_help.open)
	var quit_button: Button = %Quit
	quit_button.pressed.connect(_on_quit_pressed)
	closed.connect(_on_closed)


func _opened() -> void:
	get_tree().paused = true
	_resume.grab_focus()


func _on_closed() -> void:
	get_tree().paused = false


func _on_quit_pressed() -> void:
	close()
	quit_requested.emit()
