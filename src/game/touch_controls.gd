class_name TouchControls
extends Control
## On-screen controls: a direction pad for the left thumb, jump and hammer for the right.
## They press the same input actions as the keys, so the game does not know the difference.

signal pause_requested

const PAD_RADIUS := 56.0
const JUMP_RADIUS := 34.0
const HAMMER_RADIUS := 25.0
const PAUSE_RADIUS := 14.0
## Extra reach around each control, since thumbs are not precise.
const SLOP := 14.0
const EDGE := 10.0
const FILL := Color(0.35, 0.42, 0.65, 0.28)
const HELD := Color(0.35, 0.42, 0.65, 0.6)
const MARK := Color(0.95, 0.95, 1.0, 0.7)
const FAINT := Color(0.95, 0.95, 1.0, 0.2)
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"hammer"
]

## Set to false while there is nothing to control.
var is_active := true:
	set = set_is_active

## The control each finger went down on. Fingers keep it until they are lifted.
var _fingers: Dictionary[int, StringName] = {}
var _direction := Vector2i.ZERO
var _held: Array[StringName] = []
var _has_hammer := false


func _ready() -> void:
	Device.touch_changed.connect(_refresh.unbind(1))
	resized.connect(queue_redraw)
	_refresh()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE:
			_release_all()
			hide()
		NOTIFICATION_UNPAUSED:
			_refresh()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			_press(touch.index, touch.position)
		else:
			_lift(touch.index)
		return
	var drag := event as InputEventScreenDrag
	if drag != null and _fingers.get(drag.index, &"") == &"pad":
		_direction = TouchPad.direction(drag.position - center_of(&"pad"))
		_apply()


func set_is_active(value: bool) -> void:
	is_active = value
	_refresh()


func show_hammer(phase: HammerState.Phase) -> void:
	_has_hammer = phase == HammerState.Phase.CARRIED
	queue_redraw()


func center_of(control: StringName) -> Vector2:
	var insets := Device.side_insets() + Vector2(EDGE, EDGE)
	var right := size.x - insets.y
	match control:
		&"pad":
			return Vector2(insets.x + PAD_RADIUS, size.y - PAD_RADIUS - EDGE)
		&"jump":
			return Vector2(right - JUMP_RADIUS, size.y - JUMP_RADIUS - EDGE)
		&"hammer":
			return Vector2(right - HAMMER_RADIUS, size.y - JUMP_RADIUS * 2.0 - 60.0)
		_:
			return Vector2(right - PAUSE_RADIUS, 42.0)


func _press(finger: int, at: Vector2) -> void:
	var control := _control_at(at)
	if control == &"":
		return
	if control == &"pause":
		pause_requested.emit()
		return
	_fingers[finger] = control
	if control == &"pad":
		_direction = TouchPad.direction(at - center_of(&"pad"))
	_apply()


func _lift(finger: int) -> void:
	if _fingers.get(finger, &"") == &"pad":
		_direction = Vector2i.ZERO
	_fingers.erase(finger)
	_apply()


## The control under a point. Where their reaches overlap, the nearest edge wins.
func _control_at(at: Vector2) -> StringName:
	var radii: Dictionary[StringName, float] = {
		&"pad": PAD_RADIUS,
		&"jump": JUMP_RADIUS,
		&"hammer": HAMMER_RADIUS,
		&"pause": PAUSE_RADIUS,
	}
	var nearest := &""
	var least := SLOP
	for control in radii:
		var distance := at.distance_to(center_of(control)) - radii[control]
		if distance < least:
			least = distance
			nearest = control
	return nearest


func _apply() -> void:
	var wanted: Array[StringName] = []
	if _direction.x != 0:
		wanted.append(&"move_left" if _direction.x < 0 else &"move_right")
	if _direction.y != 0:
		wanted.append(&"move_up" if _direction.y < 0 else &"move_down")
	for control: StringName in _fingers.values():
		if control != &"pad":
			wanted.append(control)
	for action in ACTIONS:
		if wanted.has(action) and not _held.has(action):
			Input.action_press(action)
		elif _held.has(action) and not wanted.has(action):
			Input.action_release(action)
	_held = wanted
	queue_redraw()


func _release_all() -> void:
	_fingers.clear()
	_direction = Vector2i.ZERO
	_apply()


func _refresh() -> void:
	visible = is_active and Device.uses_touch and not (is_inside_tree() and get_tree().paused)
	if not visible:
		_release_all()


func _draw() -> void:
	var pad := center_of(&"pad")
	draw_circle(pad, PAD_RADIUS, FILL)
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var is_held := (
			direction.x != 0 and direction.x == _direction.x
			or direction.y != 0 and direction.y == _direction.y
		)
		_draw_arrow(pad + Vector2(direction) * 38.0, direction, Color.WHITE if is_held else MARK)
	var jump := center_of(&"jump")
	draw_circle(jump, JUMP_RADIUS, HELD if _held.has(&"jump") else FILL)
	_draw_arrow(jump, Vector2i.UP, MARK, 14.0)
	var hammer := center_of(&"hammer")
	draw_circle(hammer, HAMMER_RADIUS, HELD if _held.has(&"hammer") or _has_hammer else FILL)
	var picture := Assets.strip(&"hammer").texture
	var tint := Color.WHITE if _has_hammer else FAINT
	draw_texture_rect(picture, Rect2(hammer - Vector2(16, 16), Vector2(32, 32)), false, tint)
	var pause := center_of(&"pause")
	draw_circle(pause, PAUSE_RADIUS, FILL)
	draw_rect(Rect2(pause + Vector2(-5, -6), Vector2(4, 12)), MARK)
	draw_rect(Rect2(pause + Vector2(1, -6), Vector2(4, 12)), MARK)


func _draw_arrow(at: Vector2, direction: Vector2i, color: Color, length := 10.0) -> void:
	var forward := Vector2(direction) * length
	var side := forward.orthogonal()
	draw_colored_polygon(
		[at + forward, at - forward * 0.6 + side, at - forward * 0.6 - side], color
	)
