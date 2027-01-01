class_name PlayPanel
extends MenuPanel
## Chooses where to start: any level already reached, or the daily challenge.

const COLUMNS := 5
const TILE := Vector2(64, 32)
const PHONE_TILE := Vector2(96, 48)
const VISIBLE_ROWS := 3
const GAP := 4
const STARS: Array[ProgressData.Star] = [
	ProgressData.Star.FINISHED, ProgressData.Star.UNHURT, ProgressData.Star.COLLECTED
]

var _levels: Array[LevelData] = []
var _group: LevelGroup

@onready var _title: Label = %GroupName
@onready var _scroll: ScrollContainer = %Scroll
@onready var _tiles: GridContainer = %Tiles
@onready var _name: Label = %LevelName
@onready var _daily: Button = %Daily
@onready var _easy: CheckButton = %Easy


func _ready() -> void:
	super()
	_tiles.columns = COLUMNS
	_daily.pressed.connect(SceneRouter.play_daily)
	_easy.toggled.connect(_on_easy_toggled)
	var back: Button = %Back
	back.pressed.connect(close)


func has_levels() -> bool:
	return not Groups.library.playable_levels(Groups.selected()).is_empty()


func _opened() -> void:
	_group = Groups.selected()
	_levels = Groups.library.playable_levels(_group)
	_title.text = _group.title
	_easy.set_pressed_no_signal(Settings.easy_mode)
	var best := Progress.data.daily_best(DailyChallenge.today().day)
	_daily.text = "DAILY CHALLENGE" if best == 0 else "DAILY CHALLENGE: BEST %d" % best
	_show_tiles()


## Starts on the furthest level, so that carrying on takes one press.
func _show_tiles() -> void:
	for tile in _tiles.get_children():
		_tiles.remove_child(tile)
		tile.queue_free()
	var furthest: Button = null
	for index in _levels.size():
		var is_open := Progress.is_open(_group.id, _levels, index)
		var tile := _tile(index, is_open)
		_tiles.add_child(tile)
		if is_open:
			furthest = tile
	@warning_ignore("integer_division")
	var rows := mini((_levels.size() + COLUMNS - 1) / COLUMNS, VISIBLE_ROWS)
	_scroll.custom_minimum_size = Vector2(
		COLUMNS * (_tile_size().x + GAP) + 8, rows * (_tile_size().y + GAP)
	)
	furthest.grab_focus()


func _tile_size() -> Vector2:
	return PHONE_TILE if Device.is_phone else TILE


func _tile(index: int, is_open: bool) -> Button:
	var tile := Button.new()
	tile.custom_minimum_size = _tile_size()
	tile.disabled = not is_open
	tile.focus_mode = Control.FOCUS_ALL if is_open else Control.FOCUS_NONE
	tile.pressed.connect(SceneRouter.play_group.bind(index))
	tile.focus_entered.connect(_show_name.bind(index))
	tile.mouse_entered.connect(_show_name.bind(index))
	var rows := VBoxContainer.new()
	rows.set_anchors_preset(Control.PRESET_FULL_RECT)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(rows)
	var number := Label.new()
	number.text = str(index + 1)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(number)
	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.add_theme_constant_override("separation", 2)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(stars)
	var earned := Progress.data.stars(_levels[index].reference)
	for star in STARS:
		var picture := TextureRect.new()
		picture.texture = Assets.strip(&"star" if earned & star else &"star_empty").texture
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars.add_child(picture)
	rows.modulate.a = 1.0 if is_open else 0.3
	return tile


func _show_name(index: int) -> void:
	_name.text = "%d. %s" % [index + 1, _levels[index].title]


func _on_easy_toggled(is_on: bool) -> void:
	Settings.easy_mode = is_on
	Settings.save()
