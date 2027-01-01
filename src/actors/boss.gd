class_name Boss
extends Node2D
## Throws a barrel at regular intervals.

signal barrel_thrown(from: Vector2, direction: int)

const LIFT_SECONDS := 0.45
## In the showdown, this gives the player time to get down the ladder.
const EXPOSED_THROW_DELAY := 1.6
const THROW_SECONDS := 0.35
const FIRST_THROW_DELAY := 1.0
const HAND := Vector2(24, -14)

var interval := 2.6
var direction := 1
## True while the player is too close for him to throw.
var is_crowded := false
var _until_throw := FIRST_THROW_DELAY
var _since_throw := INF

@onready var _sprite: StripSprite = $Sprite
@onready var _switch: StripSprite = $Switch
@onready var _body: BossBody = $Body


## Uncovers his off switch and makes him safe to touch.
func expose() -> void:
	_body.is_exposed = true
	_until_throw = EXPOSED_THROW_DELAY
	_switch.show()


func switch_off() -> void:
	_switch.hide()
	_sprite.play(&"boss_off")


func _physics_process(delta: float) -> void:
	_until_throw -= delta
	_since_throw += delta
	if is_crowded:
		_until_throw = maxf(_until_throw, LIFT_SECONDS)
	if _until_throw <= 0.0:
		_until_throw += interval
		_since_throw = 0.0
		barrel_thrown.emit(position + Vector2(HAND.x * direction, HAND.y), direction)
	if _since_throw < THROW_SECONDS:
		_sprite.play(&"boss_throw")
		_sprite.flip_h = direction < 0
	elif _until_throw < LIFT_SECONDS:
		_sprite.play(&"boss_lift")
	else:
		_sprite.play(&"boss_idle")
