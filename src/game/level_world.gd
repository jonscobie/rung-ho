class_name LevelWorld
extends Node2D
## One running attempt at a level. Reports what happens; GameScreen decides what it means.

signal points_scored(points: int)
signal player_died
signal goal_reached
## Emitted when the player switches the boss off in a showdown.
signal boss_beaten

const BARREL := preload("res://src/actors/barrel.tscn")
const FIREBALL := preload("res://src/actors/fireball.tscn")
const POPUP := preload("res://src/game/score_popup.tscn")
## Burning barrels stop coming while this many are about, counting the fireballs they start.
const MAX_FIRES := 3
## A barrel waits until the player is this far away before it turns into a fireball.
const FIRE_DISTANCE := 56.0

var player: Player

var _level: LevelData
var _geometry: LevelGeometry
var _dynamics: LevelDynamics
var _girder_bodies: Array[StaticBody2D] = []
var _random := RandomNumberGenerator.new()
var _jumps := JumpTracker.new()
var _is_finished := false
var _is_showdown := false
var _boss: Boss


## Must be called before the node enters the tree. A fixed seed repeats every random choice.
## In a showdown, the player wins by reaching the boss instead of the goal.
func configure(level: LevelData, random_seed: int, is_showdown := false) -> void:
	_level = level
	_is_showdown = is_showdown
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
	_boss = LevelBuilder.build_boss(_level, _geometry)
	if _boss != null:
		_boss.barrel_thrown.connect(_on_barrel_thrown)
		add_child(_boss)
		if _is_showdown:
			_boss.expose()
	for marker in _level.markers_of(MarkerData.Kind.FIREBALL):
		_add_fireball(marker.position, _new_random())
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
	if _is_showdown and not _is_finished:
		_boss.is_crowded = Showdown.is_crowding(player.position, _boss.position)
		if Showdown.is_within_reach(player.position, _boss.position):
			_beat_boss()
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


func has_all_pickups() -> bool:
	for child in get_children():
		var item := child as Item
		if item != null and item.kind == Item.Kind.PICKUP and not item.is_queued_for_deletion():
			return false
	return true


## Whether a barrel is about to roll into the player.
func is_barrel_close(distance: float) -> bool:
	for hazard in hazards():
		var offset := (hazard.position - player.position).abs()
		if hazard is Barrel and offset.x < distance and offset.y < 20.0:
			return true
	return false


## Called when the time bonus runs out.
func expire() -> void:
	player.die()


func _add_hazard(hazard: Hazard) -> void:
	hazard.smashed.connect(_on_hazard_smashed)
	add_child(hazard)


## Each hazard gets its own, so that smashing one does not change what the others do.
func _new_random() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = _random.randi()
	return random


## Returns null if there is no girder below to stand on.
func _add_fireball(at: Vector2, random: RandomNumberGenerator) -> Fireball:
	var girder := _geometry.landing(at.x, at.y - 4.0, LevelData.SCREEN.y)
	if girder == LevelGeometry.NONE:
		return null
	var fireball: Fireball = FIREBALL.instantiate()
	fireball.motion = FireballMotion.new(_geometry, random, girder, at.x)
	_add_hazard(fireball)
	return fireball


func _fire_count() -> int:
	var count := 0
	for hazard in hazards():
		var barrel := hazard as Barrel
		var fireball := hazard as Fireball
		if barrel != null and barrel.motion.kind == BarrelKind.Type.BURNING:
			count += 1
		elif fireball != null and fireball.is_from_barrel:
			count += 1
	return count


func _award(points: int, at: Vector2) -> void:
	var popup: ScorePopup = POPUP.instantiate()
	popup.points = points
	popup.position = at
	add_child(popup)
	points_scored.emit(points)


func _beat_boss() -> void:
	_is_finished = true
	_freeze_hazards()
	for hazard in hazards():
		_scatter(hazard)
		hazard.queue_free()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_boss.switch_off()
	for child in get_children():
		if child is Goal:
			(child as Goal).rescue()
	Feedback.victory()
	Sfx.play(&"switch_off")
	_award(ScoreKeeper.SHOWDOWN_POINTS, _boss.position - Vector2(0, 40))
	boss_beaten.emit()


func _scatter(hazard: Hazard) -> void:
	var debris := Debris.new()
	debris.colors = hazard.debris_colors()
	debris.position = hazard.position
	add_child(debris)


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
	var random := _new_random()
	var kind := BarrelKind.pick(_level.tuning, random.randf())
	if kind == BarrelKind.Type.BURNING and _fire_count() >= MAX_FIRES:
		kind = BarrelKind.Type.WOOD
	barrel.motion = BarrelMotion.new(_geometry, random, _level.tuning, from, direction, kind)
	barrel.burnt_out.connect(_on_barrel_burnt_out.bind(random))
	barrel.dented.connect(_on_barrel_dented)
	_add_hazard(barrel)
	Sfx.play(&"throw")


func _on_barrel_burnt_out(barrel: Barrel, random: RandomNumberGenerator) -> void:
	if barrel.position.distance_to(player.position) < FIRE_DISTANCE:
		return
	var fireball := _add_fireball(barrel.position, random)
	if fireball == null:
		return
	fireball.is_from_barrel = true
	barrel.queue_free()
	Sfx.play(&"ignite")


func _on_barrel_dented() -> void:
	Sfx.play(&"clang")
	Feedback.dent()


func _on_hazard_smashed(hazard: Hazard) -> void:
	var poof := StripSprite.new()
	poof.looping = false
	poof.animation = &"poof"
	poof.position = hazard.position
	poof.finished.connect(poof.queue_free)
	add_child(poof)
	Sfx.play(&"smash")
	_scatter(hazard)
	Feedback.smash()
	_award(hazard.points(), hazard.position)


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
	Feedback.death()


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
		Item.Kind.GOAL when not _is_showdown:
			_is_finished = true
			_freeze_hazards()
			player.process_mode = Node.PROCESS_MODE_DISABLED
			(item as Goal).rescue()
			goal_reached.emit()
