class_name EndingPanel
extends MenuPanel
## The ending, after the boss is switched off. The player may stop there or play on.

signal continued
signal finished

@onready var _score: Label = %Score
@onready var _continue: Button = %Continue


func _ready() -> void:
	super()
	_continue.pressed.connect(close)
	closed.connect(continued.emit)
	var finish: Button = %Finish
	finish.pressed.connect(_on_finish_pressed)


func open(score := 0) -> void:
	_score.text = "SCORE %d" % score
	super.open()


func _opened() -> void:
	_continue.grab_focus()


func _on_finish_pressed() -> void:
	hide()
	finished.emit()
