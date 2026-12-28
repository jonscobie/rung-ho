class_name Hud
extends Control
## The status strip along the top of the screen.

@onready var _score: Label = %Score
@onready var _top: Label = %Top
@onready var _level: Label = %Level
@onready var _lives: Label = %Lives
@onready var _bonus: Label = %Bonus
@onready var _hammer: Label = %Hammer


func show_score(score: int, top_score: int) -> void:
	_score.text = "SCORE %06d" % score
	_top.text = "TOP %06d" % maxi(score, top_score)


func show_level(text: String) -> void:
	_level.text = text


func show_lives(lives: int) -> void:
	_lives.text = "LIVES %d" % lives


func show_bonus(value: int) -> void:
	_bonus.text = "BONUS %d" % value


func show_hammer(hammer: HammerState) -> void:
	match hammer.phase:
		HammerState.Phase.CARRIED:
			_hammer.text = "HAMMER READY"
		HammerState.Phase.ACTIVE:
			_hammer.text = "HAMMER %d" % ceili(hammer.time_left)
		_:
			_hammer.text = ""
