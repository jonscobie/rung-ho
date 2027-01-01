class_name LevelView
extends CanvasLayer
## Places the level on the screen. A computer always shows all of it. A phone shows all of it
## while the player gets ready, then zooms in and follows them.

## Emitted with the level's rectangle on the screen.
signal moved(level: Rect2)

## Height of the status strip on a phone. Matches the strip at the top of every level.
const STRIP := 24.0
const ZOOM_SECONDS := 0.6
const FOLLOW_SPEED := 7.0
## Where the player is kept, as a share of the screen. Most dangers come from above.
const FOCUS := Vector2(0.5, 0.62)
## Room beyond the sides of the level, so that thumbs do not cover a player at the edge.
const LEFT_ROOM := 136.0
const RIGHT_ROOM := 96.0
## How quickly shaking dies down, in pixels a second.
const SHAKE_FADE := 14.0

var _player: Node2D
var _overview_left := 0.0
var _followed := Vector2.ZERO
var _shake := 0.0


func _ready() -> void:
	get_viewport().size_changed.connect(_snap)
	Settings.zoom_changed.connect(_snap.unbind(1))
	Feedback.shaken.connect(_on_shaken)


func _process(delta: float) -> void:
	var was_shaking := _shake > 0.0
	_shake = maxf(0.0, _shake - SHAKE_FADE * delta)
	if not Device.is_phone or _player == null:
		if was_shaking:
			_apply()
		return
	_overview_left = maxf(0.0, _overview_left - delta)
	_followed = _followed.lerp(_target(), 1.0 - exp(-FOLLOW_SPEED * delta))
	_apply()


## Starts a level: all of it for some seconds, by the end of which the view has zoomed in.
func begin(player: Node2D, overview_seconds: float) -> void:
	_player = player
	_overview_left = overview_seconds
	_snap()


## Where the level's top left corner goes when it is centred without zoom.
static func centered(screen: Vector2) -> Vector2:
	return ((screen - Vector2(LevelData.SCREEN)) / 2.0).floor()


## Where the level's top left corner goes to follow a point in it. Room is the space allowed
## beyond the left (x) and right (y) sides.
static func following(point: Vector2, zoom: float, screen: Vector2, room: Vector2) -> Vector2:
	var size := Vector2(LevelData.SCREEN) * zoom
	var wanted := screen * FOCUS - point * zoom
	return Vector2(
		_within(wanted.x, screen.x - size.x - room.y, room.x),
		_within(wanted.y, screen.y - size.y, STRIP - LevelData.TOP * zoom)
	)


## Uses the middle when the level is too small to fill the space.
static func _within(value: float, lowest: float, highest: float) -> float:
	return (lowest + highest) / 2.0 if lowest > highest else clampf(value, lowest, highest)


func _snap() -> void:
	if Device.is_phone and _player != null:
		_followed = _target()
	_apply()


func _on_shaken(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _target() -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	if Settings.zoom <= 1.0:
		return centered(screen)
	var room := Device.side_insets() + Vector2(LEFT_ROOM, RIGHT_ROOM)
	return following(_player.position, Settings.zoom, screen, room)


func _apply() -> void:
	var whole := centered(get_viewport().get_visible_rect().size)
	var zoom := 1.0
	offset = whole
	if Device.is_phone and _player != null:
		var closeness := smoothstep(ZOOM_SECONDS, 0.0, _overview_left)
		zoom = lerpf(1.0, Settings.zoom, closeness)
		offset = whole.lerp(_followed, closeness)
	if _shake > 0.0:
		offset += Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()
	scale = Vector2(zoom, zoom)
	moved.emit(Rect2(offset, Vector2(LevelData.SCREEN) * zoom))
