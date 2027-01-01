class_name Hud
extends Control
## The status strip along the top of the screen.

const PHONE_MARGIN := 12.0

@onready var _score: Label = %Score
@onready var _top: Label = %Top
@onready var _level: Label = %Level
@onready var _lives: Label = %Lives
@onready var _bonus: Label = %Bonus
@onready var _hammer: Label = %Hammer


func _ready() -> void:
	if Device.is_phone:
		_adapt_to_phone()


## Larger text on a solid strip across the whole screen, since the level moves behind it.
func _adapt_to_phone() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = LevelView.STRIP
	var strip: ColorRect = %Strip
	strip.show()
	var row: Control = %Row
	var insets := Device.side_insets()
	row.offset_left = insets.x + PHONE_MARGIN
	row.offset_right = -insets.y - PHONE_MARGIN
	for label: Label in row.get_children():
		label.add_theme_font_size_override("font_size", 16)
		label.size_flags_horizontal = Control.SIZE_FILL
	_hammer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hammer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_top.hide()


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
			# On a phone, the hammer button lights up instead.
			_hammer.text = "" if Device.is_phone else "HAMMER READY"
		HammerState.Phase.ACTIVE:
			_hammer.text = "HAMMER %d" % ceili(hammer.time_left)
		_:
			_hammer.text = ""
