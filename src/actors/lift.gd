class_name Lift
extends AnimatableBody2D
## A moving platform. The physics engine carries the player; LiftMotion sets the height.

var motion: LiftMotion


func _physics_process(delta: float) -> void:
	motion.step(delta)
	position.y = motion.y
