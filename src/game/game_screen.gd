class_name GameScreen
extends Node
## Runs a play-through: sequences levels, lives, the bonus timer and game over.

enum Phase { READY, PLAYING, CLEARED, ENDING, OVER }
## GROUP plays levels in order for the top scores, DAILY plays one for the day's best, and
## PRACTICE plays one with unlimited attempts.
enum Mode { GROUP, DAILY, PRACTICE }

const READY_SECONDS := 1.6
const SHOWDOWN_READY_SECONDS := 2.4
const CLEARED_SECONDS := 2.4
const OVER_SECONDS := 2.6
const MUSIC: Array[StringName] = [&"music_level", &"music_level_2", &"music_level_3"]
const STAR_NAMES: Dictionary[ProgressData.Star, String] = {
	ProgressData.Star.FINISHED: "FINISHED",
	ProgressData.Star.UNHURT: "NO LIVES LOST",
	ProgressData.Star.COLLECTED: "ALL LUNCHBOXES",
}
## How close a barrel is when the hint to jump appears.
const HINT_DISTANCE := 75.0
## Just below the status strip.
const HINT_TOP := 28

var session: GameSession
var phase := Phase.READY
var world: LevelWorld

var _mode := Mode.PRACTICE
var _levels: Array[LevelData] = []
var _start := 0
var _is_easy := false
var _group_id := LevelGroup.DEFAULT_ID
var _daily: DailyChallenge
var _on_exit := Callable()
var _bonus: BonusTimer
var _is_showdown := false
## Whether a life has been lost on this level.
var _was_hurt := false
var _has_all_pickups := false
## Stars gained on the level just completed.
var _earned_stars := 0
## Whether the boss has just been beaten, so the ending comes next.
var _is_won := false
## Null except on the first level of the main game.
var _hints: HintGuide

@onready var _view: LevelView = $WorldCanvas
@onready var _surround: Surround = %Surround
@onready var _world_layer: Node2D = $WorldCanvas/WorldLayer
@onready var _hud: Hud = %Hud
@onready var _message: Label = %Message
@onready var _hint: Label = %Hint
@onready var _timer: Timer = $PhaseTimer
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _initials: InitialsEntry = %InitialsEntry
@onready var _ending: EndingPanel = %EndingPanel
@onready var _touch: TouchControls = %TouchControls


## Plays a group's levels in order, looping with rising difficulty.
func configure_group(levels: Array[LevelData], group_id: String, start := 0) -> void:
	_mode = Mode.GROUP
	_levels = levels
	_group_id = group_id
	_start = start
	_is_easy = Settings.easy_mode


## Plays the day's level, chosen from a list. It is never easy, so that scores can be compared.
func configure_daily(levels: Array[LevelData], daily: DailyChallenge) -> void:
	_mode = Mode.DAILY
	_daily = daily
	_levels = [levels[daily.level_index(levels.size())]]


## Plays one level until it is completed or abandoned, then calls on_exit.
func configure_single(level: LevelData, on_exit: Callable) -> void:
	_levels = [level]
	_on_exit = on_exit


func _ready() -> void:
	var lives := GameSession.EASY_LIVES if _is_easy else GameSession.STARTING_LIVES
	session = GameSession.new(_levels.size(), _start, lives)
	session.score.score_changed.connect(_on_score_changed)
	session.score.extra_life_earned.connect(Sfx.play.bind(&"extra_life"))
	session.lives_changed.connect(_hud.show_lives)
	_timer.timeout.connect(_on_phase_timeout)
	_pause_menu.quit_requested.connect(_exit)
	_initials.submitted.connect(_on_initials_submitted)
	_initials.closed.connect(_exit)
	_ending.continued.connect(_on_ending_continued)
	_ending.finished.connect(_on_ending_finished)
	_touch.pause_requested.connect(_pause_menu.open)
	_view.moved.connect(_surround.cover_outside)
	if _mode == Mode.GROUP and _group_id == LevelGroup.DEFAULT_ID and _start == 0:
		_hints = HintGuide.new() if Settings.hints else null
	_hud.show_lives(session.lives)
	_on_score_changed(0)
	_start_level()


func _process(_delta: float) -> void:
	_hud.show_hammer(world.player.hammer)
	var hint := _hint_text()
	if hint != _hint.text:
		_hint.text = hint
		_hint.set_anchors_and_offsets_preset(
			Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, HINT_TOP
		)
	_hint.visible = not _hint.text.is_empty()


func _physics_process(delta: float) -> void:
	if phase != Phase.PLAYING or _is_showdown:
		return
	if world.player.state != Player.State.DYING:
		_bonus.tick(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputBindings.PAUSE) and not phase in [Phase.ENDING, Phase.OVER]:
		get_viewport().set_input_as_handled()
		_pause_menu.open()


## Pauses when the player switches to another app on a phone.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and phase in [Phase.READY, Phase.PLAYING]:
		if not _pause_menu.visible:
			_pause_menu.open()


func _start_level() -> void:
	if world != null:
		_world_layer.remove_child(world)
		world.queue_free()
	var source := _levels[session.level_index()]
	if _mode == Mode.GROUP:
		Progress.reach(source.reference)
	var level := LevelSerializer.copy(source)
	level.tuning = DifficultyCurve.apply(level.tuning, session.loop())
	if _is_easy:
		DifficultyCurve.ease_off(level.tuning)
	if _is_showdown:
		Showdown.prepare(level)
	_bonus = BonusTimer.new(level.tuning.bonus)
	_bonus.changed.connect(_hud.show_bonus)
	world = LevelWorld.new()
	world.configure(level, _daily.random_seed if _mode == Mode.DAILY else randi(), _is_showdown)
	world.points_scored.connect(session.score.add)
	world.player_died.connect(_on_player_died)
	world.goal_reached.connect(_on_goal_reached)
	world.boss_beaten.connect(_on_boss_beaten)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	_world_layer.add_child(world)
	var ready_seconds := SHOWDOWN_READY_SECONDS if _is_showdown else READY_SECONDS
	_view.begin(world.player, ready_seconds)
	world.player.hammer.changed.connect(_on_hammer_changed)
	_bonus.expired.connect(world.expire)
	_touch.show_hammer(HammerState.Phase.NONE)
	_hud.show_bonus(0 if _is_showdown else _bonus.value)
	_hud.show_level(_level_name())
	if _is_showdown:
		_enter(Phase.READY, ready_seconds, "REACH HIS SWITCH!")
	else:
		_enter(Phase.READY, ready_seconds, "%s\n\nGET READY" % level.title)


func _level_name() -> String:
	match _mode:
		Mode.GROUP:
			return "LEVEL %d" % session.level_number()
		Mode.DAILY:
			return "DAILY"
		_:
			return "CUSTOM"


func _enter(next: Phase, seconds: float, message: String) -> void:
	phase = next
	_message.text = message
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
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
			Sfx.play_music(_music())
		Phase.CLEARED:
			if _mode != Mode.GROUP:
				_exit()
			elif _is_won:
				_show_ending()
			else:
				_start_level()
		Phase.OVER:
			_finish_game()


func _music() -> StringName:
	return &"music_finale" if _is_showdown else MUSIC[session.level_index() % MUSIC.size()]


## Only the main game ends in a showdown, as its last level is built for one.
func _has_showdown() -> bool:
	return _mode == Mode.GROUP and _group_id == LevelGroup.DEFAULT_ID and session.is_last_level()


func _on_goal_reached() -> void:
	Sfx.stop_music()
	Sfx.play(&"win")
	_has_all_pickups = world.has_all_pickups()
	var bonus := "BONUS %d" % _bonus.value
	if _has_showdown():
		session.score.add(_bonus.value)
		_is_showdown = true
		_enter(
			Phase.CLEARED,
			CLEARED_SECONDS,
			"%s\n\nADA HAS OPENED HIS COVER.\nNOW SWITCH HIM OFF!" % bonus
		)
		return
	_complete_level(_bonus.value)
	var rows := PackedStringArray(["RESCUED!", "", bonus])
	if _mode == Mode.DAILY:
		rows.append_array(_daily_result())
	else:
		rows.append_array(_new_stars())
	_enter(Phase.CLEARED, CLEARED_SECONDS, "\n".join(rows))


func _on_boss_beaten() -> void:
	Sfx.stop_music()
	_complete_level(0)
	_is_showdown = false
	_is_won = true
	var rows := PackedStringArray(["OLD CLANKER IS SWITCHED OFF!"])
	rows.append_array(_new_stars())
	_enter(Phase.CLEARED, CLEARED_SECONDS, "\n".join(rows))


func _complete_level(bonus: int) -> void:
	_earned_stars = 0
	if _mode == Mode.GROUP:
		var stars := int(ProgressData.Star.FINISHED)
		if not _was_hurt:
			stars |= ProgressData.Star.UNHURT
		if _has_all_pickups:
			stars |= ProgressData.Star.COLLECTED
		_earned_stars = Progress.earn(_levels[session.level_index()].reference, stars)
	if _hints != null:
		_hints = null
		Settings.hints = false
		Settings.save()
	_was_hurt = false
	session.complete_level(bonus)


func _new_stars() -> PackedStringArray:
	var rows := PackedStringArray()
	for star in STAR_NAMES:
		if _earned_stars & star:
			rows.append("NEW STAR: %s" % STAR_NAMES[star])
	if not rows.is_empty():
		rows.insert(0, "")
	return rows


## Saves the day's score, and describes it.
func _daily_result() -> PackedStringArray:
	Progress.submit_daily(_daily.day, session.score.score)
	return [
		"",
		"SCORE %d" % session.score.score,
		"TODAY'S BEST %d" % Progress.data.daily_best(_daily.day),
	]


func _show_ending() -> void:
	_is_won = false
	_touch.is_active = false
	_enter(Phase.ENDING, 0.0, "")
	Sfx.play_music(&"music_ending")
	_ending.open(session.score.score)


func _on_ending_continued() -> void:
	_touch.is_active = true
	_start_level()


func _on_ending_finished() -> void:
	_enter(Phase.OVER, 0.0, "")
	_finish_game()


func _on_player_died() -> void:
	_was_hurt = true
	# A single level is for practice, so attempts are unlimited.
	if _mode != Mode.PRACTICE:
		session.lose_life()
	if not session.is_over():
		_start_level()
		return
	Sfx.play(&"game_over")
	_touch.is_active = false
	var rows := PackedStringArray(["GAME OVER"])
	if _mode == Mode.DAILY:
		rows.append_array(_daily_result())
	_enter(Phase.OVER, OVER_SECONDS, "\n".join(rows))


func _finish_game() -> void:
	if _mode == Mode.GROUP and Scores.table_for(_board()).qualifies(session.score.score):
		_message.hide()
		_initials.open(session.score.score)
	else:
		_exit()


func _board() -> String:
	return Scores.board(_group_id, _is_easy)


func _on_initials_submitted(initials: String) -> void:
	# The level reached, not the next one, if the player stopped at the ending.
	var level := session.level_number() if session.is_over() else session.levels_completed
	Scores.submit(_board(), initials, session.score.score, level)
	_exit()


func _on_score_changed(score: int) -> void:
	var top := Scores.table_for(_board()).top_score()
	if _mode == Mode.DAILY:
		top = Progress.data.daily_best(_daily.day)
	_hud.show_score(score, top)


func _on_hammer_changed(hammer_phase: HammerState.Phase) -> void:
	_touch.show_hammer(hammer_phase)
	match hammer_phase:
		HammerState.Phase.ACTIVE:
			Sfx.play_music(&"music_hammer")
		HammerState.Phase.NONE:
			Sfx.play_music(_music())


func _hint_text() -> String:
	if _hints == null or phase != Phase.PLAYING:
		return ""
	var player := world.player
	match _hints.update(player.state, player.hammer.phase, world.is_barrel_close(HINT_DISTANCE)):
		HintGuide.Hint.CLIMB:
			return "CLIMB THE LADDERS TO REACH ADA: %s" % _control(&"move_up", "SLIDE UP")
		HintGuide.Hint.JUMP:
			return "JUMP THE BARREL: %s" % _control(&"jump", "RIGHT THUMB")
		HintGuide.Hint.HAMMER:
			return "SWING YOUR HAMMER: %s" % _control(&"hammer", "TAP IT")
		_:
			return ""


func _control(action: StringName, touch: String) -> String:
	return touch if Device.uses_touch else InputBindings.keys_text(action, " OR ")
