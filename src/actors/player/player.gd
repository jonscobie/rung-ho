class_name Player
extends CharacterBody2D
## The player character. The origin is between the feet.

## Emitted when a jump or fall ends safely, on a surface or a ladder.
signal landed
## Emitted on the fatal hit, before the death animation.
signal dying
## Emitted when the death animation is over.
signal died
signal item_touched(item: Item)

enum State { GROUND, AIR, CLIMB, HAMMER, DYING }

const HALF_WIDTH := 6.0
const HAMMER_UP := Vector2(0, -14)
const HAMMER_DOWN := Vector2(13, 1)
const FALL_LIMIT := 16.0
## Node positions are stored with less precision than ladder heights, so the two can
## differ slightly even when the player is exactly at the end.
const LADDER_END_MARGIN := 0.01

@export var tuning: PlayerTuning

var geometry: LevelGeometry
var state := State.AIR
var facing := 1
var hammer: HammerState

var _ladder: LadderSpan
## False just after stepping off a ladder, so that it is not caught again at once.
var _can_catch_ladder := false
var _takeoff_y := 0.0
var _jump_buffered := 0.0
var _death_time := 0.0

@onready var _sprite: StripSprite = $Sprite
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _hammer_area: Area2D = $HammerArea
@onready var _hammer_sprite: StripSprite = $HammerArea/Sprite


func _ready() -> void:
	hammer = HammerState.new(tuning.hammer_seconds)
	_takeoff_y = position.y
	_update_visuals()


func _physics_process(delta: float) -> void:
	_jump_buffered = maxf(0.0, _jump_buffered - delta)
	if Input.is_action_just_pressed(&"jump"):
		_jump_buffered = tuning.jump_buffer
	hammer.tick(delta)
	match state:
		State.GROUND:
			_process_ground()
		State.AIR:
			_process_air(delta)
		State.CLIMB:
			_process_climb(delta)
		State.HAMMER:
			_process_hammer(delta)
		State.DYING:
			_process_dying(delta)
	if state != State.DYING:
		_check_contacts()
	_update_visuals()


func is_airborne() -> bool:
	return state == State.AIR


func is_standing() -> bool:
	return state in [State.GROUND, State.HAMMER] and is_on_floor()


func die() -> void:
	if state == State.DYING:
		return
	state = State.DYING
	_death_time = tuning.death_seconds
	velocity = Vector2.ZERO
	dying.emit()


func _process_ground() -> void:
	if Input.is_action_just_pressed(&"hammer") and hammer.activate():
		state = State.HAMMER
		return
	if _try_climb():
		return
	if _jump_buffered > 0.0:
		_jump_buffered = 0.0
		_takeoff_y = position.y
		velocity.y = -tuning.jump_speed
		_can_catch_ladder = true
		state = State.AIR
		Sfx.play(&"jump")
		_move()
		return
	_walk(tuning.walk_speed)
	velocity.y = 0.0
	_takeoff_y = position.y
	_move()
	if not is_on_floor():
		_can_catch_ladder = true
		state = State.AIR


func _process_air(delta: float) -> void:
	if _can_catch_ladder and _try_catch_ladder():
		return
	var target := _walk_input() * tuning.walk_speed
	velocity.x = move_toward(velocity.x, target, tuning.air_acceleration * delta)
	_apply_gravity(delta)
	_move()
	if is_on_floor():
		_land(State.GROUND)


func _process_climb(delta: float) -> void:
	var input := _climb_input()
	position.y = LadderRules.climb(_ladder, position.y, input * tuning.climb_speed * delta)
	var is_leaving_top := input < 0 and position.y <= _ladder.top + LADDER_END_MARGIN
	var is_leaving_bottom := input > 0 and position.y >= _ladder.bottom - LADDER_END_MARGIN
	if is_leaving_top or is_leaving_bottom:
		# Finish just above the girder so that it catches the player.
		position.y -= 1.0
		_takeoff_y = position.y
		velocity = Vector2.ZERO
		_ladder = null
		_can_catch_ladder = false
		state = State.AIR


func _process_hammer(delta: float) -> void:
	if not hammer.is_active():
		state = State.GROUND if is_on_floor() else State.AIR
		return
	_walk(tuning.hammer_walk_speed)
	var was_on_floor := is_on_floor()
	if was_on_floor:
		velocity.y = 0.0
		_takeoff_y = position.y
	else:
		_apply_gravity(delta)
	_move()
	if is_on_floor() and not was_on_floor:
		_land(State.HAMMER)


func _process_dying(delta: float) -> void:
	if _death_time <= 0.0:
		return
	_death_time -= delta
	if _death_time <= 0.0:
		died.emit()


func _land(next: State) -> void:
	if position.y - _takeoff_y > tuning.fatal_fall:
		die()
		return
	state = next
	landed.emit()


func _try_climb() -> bool:
	var input := _climb_input()
	if input == 0:
		return false
	_ladder = LadderRules.find_ladder(geometry, position, input)
	if _ladder == null:
		return false
	_hold_ladder()
	return true


## Pressing up or down in mid-air catches a ladder within reach.
func _try_catch_ladder() -> bool:
	if _climb_input() == 0:
		return false
	_ladder = LadderRules.find_ladder_in_air(geometry, position)
	if _ladder == null:
		return false
	_hold_ladder()
	landed.emit()
	return true


func _hold_ladder() -> void:
	state = State.CLIMB
	position.x = _ladder.x
	velocity = Vector2.ZERO


func _walk(speed: float) -> void:
	velocity.x = _walk_input() * speed


func _apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + tuning.gravity * delta, tuning.max_fall_speed)


func _move() -> void:
	move_and_slide()
	position.x = clampf(position.x, HALF_WIDTH, LevelData.SCREEN.x - HALF_WIDTH)
	if absf(velocity.x) > 1.0:
		facing = 1 if velocity.x > 0.0 else -1
	if position.y > LevelData.SCREEN.y + FALL_LIMIT:
		die()


## The hammer is checked first so that a barrel it reaches cannot also kill.
func _check_contacts() -> void:
	_place_hammer()
	if state == State.HAMMER:
		for area in _hammer_area.get_overlapping_areas():
			var target := area as Hazard
			if target != null:
				target.smash()
	for area in _hurtbox.get_overlapping_areas():
		if area.is_queued_for_deletion():
			continue
		var hazard := area as Hazard
		if hazard != null and not hazard.is_harmless():
			die()
			return
		var item := area as Item
		if item != null:
			item_touched.emit(item)


func _place_hammer() -> void:
	var is_down := hammer.is_swung_down()
	var offset := HAMMER_DOWN if is_down else HAMMER_UP
	_hammer_area.position = Vector2(offset.x * facing, offset.y)
	_hammer_sprite.play(&"hammer_swing" if is_down else &"hammer")
	_hammer_sprite.flip_h = facing < 0


func _update_visuals() -> void:
	_hammer_area.visible = state == State.HAMMER
	_sprite.flip_h = facing < 0
	var is_moving := absf(velocity.x) > 1.0
	_sprite.process_mode = Node.PROCESS_MODE_INHERIT
	match state:
		State.GROUND:
			_sprite.play(_pose(&"walk") if is_moving else _pose(&"idle"))
		State.AIR:
			_sprite.play(_pose(&"jump"))
		State.CLIMB:
			_sprite.play(_pose(&"climb"))
			if _climb_input() == 0:
				_sprite.process_mode = Node.PROCESS_MODE_DISABLED
		State.HAMMER:
			var is_down := hammer.is_swung_down()
			_sprite.play(&"player_hammer_down" if is_down else &"player_hammer_up")
			if not is_moving:
				_sprite.process_mode = Node.PROCESS_MODE_DISABLED
		State.DYING:
			_sprite.play(&"player_die")


## A carried hammer shows on the player's back until it is used.
func _pose(pose: StringName) -> StringName:
	var is_carrying := hammer.phase == HammerState.Phase.CARRIED
	return StringName(("player_carry_%s" if is_carrying else "player_%s") % pose)


func _walk_input() -> int:
	return int(signf(Input.get_axis(&"move_left", &"move_right")))


func _climb_input() -> int:
	return int(signf(Input.get_axis(&"move_up", &"move_down")))
