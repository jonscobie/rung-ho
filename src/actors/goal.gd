class_name Goal
extends Item
## Ada, the inventor who built the boss. She calls for help until the player arrives.

@onready var _bubble: StripSprite = $Bubble
@onready var _heart: StripSprite = $Heart


func rescue() -> void:
	_bubble.hide()
	_heart.show()
