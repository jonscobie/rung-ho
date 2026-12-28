class_name Barrel
extends Hazard
## Displays a rolling barrel; BarrelMotion decides where it goes.

var motion: BarrelMotion

@onready var _sprite: StripSprite = $Sprite


func _ready() -> void:
	position = motion.position


func _physics_process(delta: float) -> void:
	motion.step(delta)
	position = motion.position
	var is_on_ladder := motion.mode == BarrelMotion.Mode.LADDER
	_sprite.play(&"barrel_drop" if is_on_ladder else &"barrel_roll")
	_sprite.flip_h = motion.direction < 0
	if motion.is_gone():
		queue_free()
