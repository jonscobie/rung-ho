class_name Item
extends Area2D
## Something the player collects by touch.

enum Kind { HAMMER, PICKUP, GOAL }

@export var kind := Kind.PICKUP
