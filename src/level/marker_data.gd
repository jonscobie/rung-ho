class_name MarkerData
extends RefCounted
## A single placed object, positioned by the centre of its base.

enum Kind { PLAYER, GOAL, BOSS, HAMMER, PICKUP, FIREBALL }

## Names used in level files. Order matches Kind.
const NAMES: Array[String] = ["player", "goal", "boss", "hammer", "pickup", "fireball"]

var kind: Kind
var position: Vector2i


func _init(p_kind: Kind, p_position: Vector2i) -> void:
	kind = p_kind
	position = p_position
