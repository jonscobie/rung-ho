class_name LevelWorld
extends Node2D
## One running attempt at a level. Reports what happens; GameScreen decides what it means.

signal points_scored(points: int)
signal player_died
signal goal_reached

const BARREL := preload("res://src/actors/barrel.tscn")
const FIREBALL := preload("res://src/actors/fireball.tscn")
const POPUP := preload("res://src/game/score_popup.tscn")
const HAZARD_GROUP := &"hazards"

var player: Player

var _level: LevelData
var _geometry: LevelGeometry
var _dynamics: LevelDynamics
var _girder_bodies: Array[StaticBody2D] = []
var _random := RandomNumberGenerator.new()
var _jumps := JumpTracker.new()
var _is_finished := false


## Must be called before the node enters the tree. A fixed seed repeats every random choice.
func configure(level: LevelData, random_seed: int) -> void:
	_level = level
	_geometry = LevelGeometry.new(level)
	_dynamics = LevelDynamics.new(_geometry)
	_dynamics.girder_changed.connect(_on_girder_changed)
	_random.seed = random_seed


func _ready() -> void:
	var canvas := LevelCanvas.new()
	canvas.level = _level
	canvas.animate(_geometry, _dynamics)
	add_child(canvas)
	_girder_bodies = LevelBuilder.build_girders(_level)
	for body in _girder_bodies:
		add_child(body)
	for lift in LevelBuilder.build_lifts(_level):
		add_child(lift)
	for item in LevelBuilder.build_items(_level, _geometry):
		add_child(item)
	var boss := LevelBuilder.build_boss(_level, _geometry)
	if boss != null:
		boss.barrel_thrown.connect(_on_barrel_thrown)
		add_child(boss)
	for marker in _level.markers_of(MarkerData.Kind.FIREBALL):
		_add_fireball(marker.position)
	player = LevelBuilder.build_player(_level, _geometry)
	player.landed.connect(_on_player_landed)
	player.dying.connect(_on_player_dying)
	player.died.connect(player_died.emit)
	player.item_touched.connect(_on_item_touched)
	add_child(player)


func _physics_process(delta: float) -> void:
	_dynamics.step(delta)
	if player.is_standing():
		_dynamics.stand_at(player.position)
	if not player.is_airborne():
		return
	for hazard in hazards():
		_jumps.observe(player.position, hazard.get_instance_id(), hazard.position)


func hazards() -> Array[Hazard]:
	var result: Array[Hazard] = []
	for child in get_children():
		if child is Hazard and not child.is_queued_for_deletion():
			result.append(child as Hazard)
	return result


## Called when the time bonus runs out.
func expire() -> void:
	player.die()


func _add_hazard(hazard: Hazard) -> void:
	hazard.smashed.connect(_on_hazard_smashed)
	add_child(hazard)


func _add_fireball(at: Vector2) -> void:
	var girder := _geometry.landing(at.x, at.y - 4.0, LevelData.SCREEN.y)
	if girder == LevelGeometry.NONE:
		return
	var fireball: Fireball = FIREBALL.instantiate()
	fireball.motion = FireballMotion.new(_geometry, _random, girder, at.x)
	_add_hazard(fireball)


func _award(points: int, at: Vector2) -> void:
	var popup: ScorePopup = POPUP.instantiate()
	popup.points = points
	popup.position = at
	add_child(popup)
	points_scored.emit(points)


func _freeze_hazards() -> void:
	for child in get_children():
		if child is Hazard or child is Boss:
			child.process_mode = Node.PROCESS_MODE_DISABLED


func _on_girder_changed(index: int, is_solid: bool) -> void:
	_girder_bodies[index].collision_layer = 1 if is_solid else 0
	if not is_solid:
		Sfx.play(&"crumble")


func _on_barrel_thrown(from: Vector2, direction: int) -> void:
	var barrel: Barrel = BARREL.instantiate()
	barrel.motion = BarrelMotion.new(_geometry, _random, _level.tuning, from, direction)
	_add_hazard(barrel)
	Sfx.play(&"throw")


func _on_hazard_smashed(hazard: Hazard) -> void:
	var poof := StripSprite.new()
	poof.looping = false
	poof.animation = &"poof"
	poof.position = hazard.position
	poof.finished.connect(poof.queue_free)
	add_child(poof)
	Sfx.play(&"smash")
	_award(ScoreKeeper.SMASH_POINTS, hazard.position)


func _on_player_landed() -> void:
	var points := ScoreKeeper.jump_points(_jumps.finish())
	if points > 0:
		Sfx.play(&"score")
		_award(points, player.position)


func _on_player_dying() -> void:
	_is_finished = true
	_freeze_hazards()
	Sfx.stop_music()
	Sfx.play(&"die")


func _on_item_touched(item: Item) -> void:
	if _is_finished:
		return
	match item.kind:
		Item.Kind.HAMMER:
			if player.hammer.pick_up():
				Sfx.play(&"pickup")
				item.queue_free()
		Item.Kind.PICKUP:
			Sfx.play(&"pickup")
			item.queue_free()
			_award(ScoreKeeper.PICKUP_POINTS, item.position)
		Item.Kind.GOAL:
			_is_finished = true
			_freeze_hazards()
			player.process_mode = Node.PROCESS_MODE_DISABLED
			(item as Goal).rescue()
			goal_reached.emit()
