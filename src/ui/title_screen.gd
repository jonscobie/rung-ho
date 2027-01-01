class_name TitleScreen
extends Control
## The main menu.

@onready var _play: Button = %Play
@onready var _play_panel: PlayPanel = %PlayPanel
@onready var _top: Label = %Top
@onready var _group_button: Button = %Group
@onready var _groups: GroupsPanel = %GroupsPanel
@onready var _custom: Button = %Custom
@onready var _editor: Button = %Editor
@onready var _picker: LevelPicker = %LevelPicker
@onready var _scores_button: Button = %HighScores
@onready var _options_button: Button = %Options
@onready var _help_button: Button = %Help
@onready var _quit: Button = %Quit
@onready var _options: OptionsPanel = %OptionsPanel
@onready var _high_scores: HighScoresPanel = %HighScoresPanel
@onready var _help: HelpPanel = %HelpPanel


func _ready() -> void:
	var project_name: String = ProjectSettings.get_setting("application/config/name")
	var title: Label = %Title
	title.text = project_name
	var version: Label = %Version
	version.text = "V%s" % ProjectSettings.get_setting("application/config/version")
	_connect_button(_play, _open_play_panel)
	for panel: MenuPanel in [_play_panel, _options]:
		panel.closed.connect(_show_group)
	_connect_button(_group_button, _groups.open)
	_groups.group_selected.connect(_show_group)
	_show_group()
	_connect_button(_custom, _picker.open)
	_connect_button(_editor, SceneRouter.show_editor)
	_picker.level_chosen.connect(_on_level_chosen)
	_connect_button(_scores_button, _high_scores.open)
	_connect_button(_options_button, _options.open)
	_connect_button(_help_button, _help.open)
	_connect_button(_quit, get_tree().quit)
	# Making and importing levels needs a computer.
	_custom.visible = not Device.is_phone
	_editor.visible = not Device.is_phone
	_play.grab_focus()


## The back gesture leaves the game, as it does in other phone apps.
func _unhandled_input(event: InputEvent) -> void:
	if Device.is_phone and event.is_action_pressed(&"ui_cancel"):
		get_tree().quit()


func _connect_button(button: Button, action: Callable) -> void:
	button.pressed.connect(Sfx.play.bind(&"menu_select"))
	button.pressed.connect(action)
	button.focus_entered.connect(Sfx.play.bind(&"menu_move"))


func _on_level_chosen(level: LevelData, _path: String) -> void:
	SceneRouter.play_level(level, SceneRouter.show_title)


func _show_group() -> void:
	var group := Groups.selected()
	_group_button.text = "GROUP: %s" % group.title
	var board := Scores.board(group.id, Settings.easy_mode)
	var label := "TOP EASY SCORE" if Settings.easy_mode else "TOP SCORE"
	_top.text = "%s %06d" % [label, Scores.table_for(board).top_score()]


func _open_play_panel() -> void:
	if _play_panel.has_levels():
		_play_panel.open()
	else:
		_top.text = "THIS GROUP HAS NO LEVELS THAT CAN BE PLAYED"
