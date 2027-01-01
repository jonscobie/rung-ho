class_name DetailsPanel
extends MenuPanel
## Edits a level's name and difficulty.

var document: EditorDocument

@onready var _title: LineEdit = %LevelTitle
@onready var _author: LineEdit = %Author
@onready var _interval: HSlider = %Interval
@onready var _speed: HSlider = %Speed
@onready var _chance: HSlider = %Chance
@onready var _bouncy: HSlider = %Bouncy
@onready var _burning: HSlider = %Burning
@onready var _steel: HSlider = %Steel
@onready var _bonus: HSlider = %Bonus


func _ready() -> void:
	super()
	_title.max_length = LevelSerializer.MAX_NAME_LENGTH
	_author.max_length = LevelSerializer.MAX_NAME_LENGTH
	for slider: HSlider in [_interval, _speed, _chance, _bouncy, _burning, _steel, _bonus]:
		slider.value_changed.connect(_show_values.unbind(1))
	var apply: Button = %Apply
	apply.pressed.connect(_on_apply_pressed)
	var back: Button = %Back
	back.pressed.connect(close)


func _opened() -> void:
	var tuning := document.level.tuning
	_title.text = document.level.title
	_author.text = document.level.author
	_interval.value = tuning.barrel_interval
	_speed.value = tuning.barrel_speed
	_chance.value = tuning.ladder_chance
	_bouncy.value = tuning.bouncy_chance
	_burning.value = tuning.burning_chance
	_steel.value = tuning.steel_chance
	_bonus.value = tuning.bonus
	_show_values()
	_title.grab_focus()
	_title.select_all()


func _show_values() -> void:
	_set_value("%IntervalValue", "%.1fS" % _interval.value)
	_set_value("%SpeedValue", "%d" % _speed.value)
	_set_value("%ChanceValue", _percentage(_chance))
	_set_value("%BouncyValue", _percentage(_bouncy))
	_set_value("%BurningValue", _percentage(_burning))
	_set_value("%SteelValue", _percentage(_steel))
	_set_value("%BonusValue", "%d" % _bonus.value)


func _percentage(slider: HSlider) -> String:
	return "%d%%" % roundi(slider.value * 100.0)


func _set_value(path: NodePath, text: String) -> void:
	var label: Label = get_node(path)
	label.text = text


func _on_apply_pressed() -> void:
	var tuning := LevelTuning.new()
	tuning.barrel_interval = _interval.value
	tuning.barrel_speed = _speed.value
	tuning.ladder_chance = _chance.value
	tuning.bouncy_chance = _bouncy.value
	tuning.burning_chance = _burning.value
	tuning.steel_chance = _steel.value
	tuning.bonus = roundi(_bonus.value)
	document.set_details(_title.text, _author.text, tuning)
	close()
