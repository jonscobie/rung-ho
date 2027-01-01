class_name Fireball
extends Hazard
## Displays a wandering fireball; FireballMotion decides where it goes.

const BOB_HEIGHT := 2.0
const BOB_SPEED := 9.0

var motion: FireballMotion
## True if a burning barrel started it, rather than the level.
var is_from_barrel := false
var _time := 0.0

@onready var _sprite: StripSprite = $Sprite


func _ready() -> void:
	position = motion.position


func _physics_process(delta: float) -> void:
	motion.step(delta)
	position = motion.position
	_time += delta
	_sprite.position.y = -absf(sin(_time * BOB_SPEED)) * BOB_HEIGHT
	_sprite.flip_h = motion.direction < 0
