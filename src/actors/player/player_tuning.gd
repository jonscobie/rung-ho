class_name PlayerTuning
extends Resource
## How the player character handles. Edit player_tuning.tres to adjust the feel.

@export var walk_speed := 80.0
@export var climb_speed := 52.0
@export var hammer_walk_speed := 70.0
@export var jump_speed := 148.0
@export var gravity := 500.0
@export var max_fall_speed := 260.0
## How quickly direction can change in mid-air, in pixels per second squared.
@export var air_acceleration := 180.0
## A jump pressed this long before landing still counts.
@export var jump_buffer := 0.1
## Landing further than this below the take-off point is fatal.
@export var fatal_fall := 48.0
@export var hammer_seconds := 9.0
@export var death_seconds := 1.6
