class_name GameScreen
extends Node
## Runs a play-through: sequences levels, lives, the bonus timer and game over.

enum Phase { READY, PLAYING, CLEARED, OVER }

const READY_SECONDS := 1.6
const CLEARED_SECONDS := 2.4
const OVER_SECONDS := 2.6

var session: GameSession
var phase := Phase.READY
var world: LevelWorld

var _levels: Array[LevelData] = []
var _is_campaign := false
var _group_id := LevelGroup.DEFAULT_ID
var _on_exit := Callable()
var _bonus: BonusTimer

@onready var _world_canvas: CanvasLayer = $WorldCanvas
@onready var _world_layer: Node2D = $WorldCanvas/WorldLayer
@onready var _hud: Hud = %Hud
@onready var _message: Label = %Message
@onready var _timer: Timer = $PhaseTimer
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _initials: InitialsEntry = %InitialsEntry
@onready var _touch: TouchControls = %TouchControls


## Plays a group's levels in order, looping with rising difficulty.
func configure_group(levels: Array[LevelData], group_id: String) -> void:
	_is_campaign = true
	_levels = levels
	_group_id = group_id


## Plays one level until it is completed or abandoned, then calls on_exit.
func configure_single(level: LevelData, on_exit: Callable) -> void:
	_levels = [level]
	_on_exit = on_exit


func _ready() -> void:
	session = GameSession.new(_levels.size())
	session.score.score_changed.connect(_on_score_changed)
	session.score.extra_life_earned.connect(Sfx.play.bind(&"extra_life"))
	session.lives_changed.connect(_hud.show_lives)
	_timer.timeout.connect(_on_phase_timeout)
	_pause_menu.quit_requested.connect(_exit)
	_initials.submitted.connect(_on_initials_submitted)
	_initials.closed.connect(_exit)
	_touch.pause_requested.connect(_pause_menu.open)
	get_viewport().size_changed.connect(_center_world)
	_center_world()
	_hud.show_lives(session.lives)
	_on_score_changed(0)
	_start_level()


func _process(_delta: float) -> void:
	_hud.show_hammer(world.player.hammer)


func _physics_process(delta: float) -> void:
	if phase == Phase.PLAYING and world.player.state != Player.State.DYING:
		_bonus.tick(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputBindings.PAUSE) and phase != Phase.OVER:
		get_viewport().set_input_as_handled()
		_pause_menu.open()


## Pauses when the player switches to another app on a phone.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and phase in [Phase.READY, Phase.PLAYING]:
		if not _pause_menu.visible:
			_pause_menu.open()


func _center_world() -> void:
	_world_canvas.offset = Surround.level_origin(get_viewport().get_visible_rect().size)


func _start_level() -> void:
	if world != null:
		_world_layer.remove_child(world)
		world.queue_free()
	var level := LevelSerializer.copy(_levels[session.level_index()])
	level.tuning = DifficultyCurve.apply(level.tuning, session.loop())
	_bonus = BonusTimer.new(level.tuning.bonus)
	_bonus.changed.connect(_hud.show_bonus)
	world = LevelWorld.new()
	world.configure(level, randi())
	world.points_scored.connect(session.score.add)
	world.player_died.connect(_on_player_died)
	world.goal_reached.connect(_on_goal_reached)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	_world_layer.add_child(world)
	world.player.hammer.changed.connect(_on_hammer_changed)
	_bonus.expired.connect(world.expire)
	_touch.show_hammer(HammerState.Phase.NONE)
	_hud.show_bonus(_bonus.value)
	_hud.show_level("LEVEL %d" % session.level_number() if _is_campaign else "CUSTOM")
	_enter(Phase.READY, READY_SECONDS, "%s\n\nGET READY" % level.title)


func _enter(next: Phase, seconds: float, message: String) -> void:
	phase = next
	_message.text = message
	_message.visible = not message.is_empty()
	if seconds > 0.0:
		_timer.start(seconds)


func _exit() -> void:
	Sfx.stop_music()
	if _on_exit.is_valid():
		_on_exit.call()
	else:
		SceneRouter.show_title()


func _on_phase_timeout() -> void:
	match phase:
		Phase.READY:
			world.process_mode = Node.PROCESS_MODE_INHERIT
			_enter(Phase.PLAYING, 0.0, "")
			Sfx.play_music(&"music_level")
		Phase.CLEARED:
			if _is_campaign:
				_start_level()
			else:
				_exit()
		Phase.OVER:
			_finish_game()


func _on_goal_reached() -> void:
	Sfx.stop_music()
	Sfx.play(&"win")
	session.complete_level(_bonus.value)
	_enter(Phase.CLEARED, CLEARED_SECONDS, "RESCUED!\n\nBONUS %d" % _bonus.value)


func _on_player_died() -> void:
	# A single level is for practice, so attempts are unlimited.
	if _is_campaign:
		session.lose_life()
	if session.is_over():
		Sfx.play(&"game_over")
		_touch.is_active = false
		_enter(Phase.OVER, OVER_SECONDS, "GAME OVER")
	else:
		_start_level()


func _finish_game() -> void:
	if _is_campaign and Scores.table_for(_group_id).qualifies(session.score.score):
		_message.hide()
		_initials.open(session.score.score)
	else:
		_exit()


func _on_initials_submitted(initials: String) -> void:
	Scores.submit(_group_id, initials, session.score.score, session.level_number())
	_exit()


func _on_score_changed(score: int) -> void:
	_hud.show_score(score, Scores.table_for(_group_id).top_score())


func _on_hammer_changed(hammer_phase: HammerState.Phase) -> void:
	_touch.show_hammer(hammer_phase)
	match hammer_phase:
		HammerState.Phase.ACTIVE:
			Sfx.play_music(&"music_hammer")
		HammerState.Phase.NONE:
			Sfx.play_music(&"music_level")
