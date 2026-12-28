class_name ConfirmPanel
extends MenuPanel
## Asks a yes or no question. Escape and "no" both leave things unchanged.

var _action := Callable()

@onready var _question: Label = %Question
@onready var _yes: Button = %Yes
@onready var _no: Button = %No


func _ready() -> void:
	super()
	_yes.pressed.connect(_on_yes_pressed)
	_no.pressed.connect(close)


func ask(question: String, yes_text: String, action: Callable) -> void:
	_question.text = question
	_yes.text = yes_text
	_action = action
	open()


func _opened() -> void:
	_no.grab_focus()


func _on_yes_pressed() -> void:
	close()
	_action.call()
