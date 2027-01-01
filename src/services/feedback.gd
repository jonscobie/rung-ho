extends Node
## Autoload. Makes events feel heavy: a brief freeze, screen shake and vibration.
## The player can turn off shaking, which includes the freeze, and vibration in the options.

## Strength is in game pixels.
signal shaken(strength: float)

const FROZEN_SPEED := 0.05

var _freezes := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func dent() -> void:
	_shake(1.5, 0.03)
	_vibrate(20, 0.4)


func smash() -> void:
	_shake(2.5, 0.06)
	_vibrate(35, 0.6)


func death() -> void:
	_shake(6.0, 0.1)
	_vibrate(220, 1.0)


func victory() -> void:
	_shake(8.0, 0.2)
	_vibrate(350, 1.0)


func _shake(strength: float, freeze_seconds: float) -> void:
	if not Settings.shake:
		return
	shaken.emit(strength)
	_freezes += 1
	Engine.time_scale = FROZEN_SPEED
	await get_tree().create_timer(freeze_seconds, true, false, true).timeout
	_freezes -= 1
	if _freezes == 0:
		Engine.time_scale = 1.0


func _vibrate(milliseconds: int, strength: float) -> void:
	if not Settings.vibration:
		return
	if Device.uses_touch:
		Input.vibrate_handheld(milliseconds, strength)
		return
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, strength * 0.5, strength, milliseconds / 1000.0)
