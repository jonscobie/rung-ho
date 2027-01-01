extends GutTest
## Walks the real player through every built-in level, without hazards, to prove that
## the ladders, girders and jumps connect in practice and not only in the validator.

const MAX_FRAMES := 60 * 60
const SHOWDOWNS := 8
const JUMP_DISTANCE := 34.0

## The next girder on the way to the goal, for each girder visited in this level.
var _route: Dictionary[int, int] = {}


func after_each() -> void:
	_release()


func test_every_level_can_be_finished() -> void:
	var library := LevelLibrary.new()
	for path in library.built_in_paths():
		var level := library.load_level(path).level
		level.markers = level.markers.filter(
			func(marker: MarkerData) -> bool:
				return marker.kind in [MarkerData.Kind.PLAYER, MarkerData.Kind.GOAL]
		)
		await _finish(path, level)


## Plays the finale with real barrels, jumping each one as it comes.
func test_showdown_can_be_won() -> void:
	var library := LevelLibrary.new()
	var wins := 0
	for random_seed in SHOWDOWNS:
		var level := library.load_level(library.built_in_paths()[-1]).level
		Showdown.prepare(level)
		wins += int(await _play_showdown(level, random_seed))
	assert_gt(wins, SHOWDOWNS / 2, "Won %d of %d" % [wins, SHOWDOWNS])
	gut.p("Won %d of %d showdowns" % [wins, SHOWDOWNS])


func _play_showdown(level: LevelData, random_seed: int) -> bool:
	var world := LevelWorld.new()
	world.configure(level, random_seed, true)
	world.hide()
	add_child(world)
	watch_signals(world)
	_route.clear()
	var geometry := LevelGeometry.new(level)
	var boss := level.first_marker(MarkerData.Kind.BOSS).position
	var boss_girder := geometry.landing(boss.x, boss.y - 4.0, 360)
	for _i in 60 * 40:
		if (
			get_signal_emit_count(world, "boss_beaten") > 0
			or get_signal_emit_count(world, "player_died") > 0
		):
			break
		# A press only counts from the next frame, so jump is held until the player takes off.
		if not (Input.is_action_pressed(&"jump") and world.player.is_standing()):
			_steer(world.player, geometry, boss_girder, boss.x)
			if world.player.is_standing() and world.is_barrel_close(JUMP_DISTANCE):
				Input.action_press(&"jump")
		await get_tree().physics_frame
	var is_won: bool = get_signal_emit_count(world, "boss_beaten") > 0
	_release()
	remove_child(world)
	autofree(world)
	return is_won


func _finish(path: String, level: LevelData) -> void:
	var world := LevelWorld.new()
	world.configure(level, 1)
	world.hide()  # Drawing is slow and does not affect the result.
	add_child(world)
	watch_signals(world)
	_route.clear()
	var geometry := LevelGeometry.new(level)
	var goal := level.first_marker(MarkerData.Kind.GOAL)
	var goal_girder := geometry.landing(goal.position.x, goal.position.y - 4.0, 360)
	for _i in MAX_FRAMES:
		if get_signal_emit_count(world, "goal_reached") > 0:
			break
		_steer(world.player, geometry, goal_girder, goal.position.x)
		await get_tree().physics_frame
	assert_signal_emitted(world, "goal_reached", "%s stuck at %s" % [path, world.player.position])
	_release()
	# Removed now, or its girders would hold up the player in the next level. GUT frees it
	# later, because it must still exist when GUT stops watching its signals.
	remove_child(world)
	autofree(world)


## Takes the next step of the shortest route to the goal's girder.
func _steer(player: Player, geometry: LevelGeometry, goal_girder: int, goal_x: float) -> void:
	if player.state == Player.State.CLIMB:
		return
	_release()
	var girder := geometry.nearest_surface(player.position, 6.0)
	if girder == LevelGeometry.NONE:
		return
	if girder == goal_girder:
		_walk_towards(player, goal_x)
		return
	if not _route.has(girder):
		_route[girder] = _next_girder(geometry, girder, goal_girder)
	var next := _route[girder]
	if next == LevelGeometry.NONE:
		return
	var ladder := _ladder_between(geometry, girder, next)
	if ladder == null:
		_walk_towards(player, geometry.girders[next].start.x + 8.0)
	elif absf(player.position.x - ladder.x) <= 2.0:
		Input.action_press(&"move_up" if ladder.lower == girder else &"move_down")
	else:
		_walk_towards(player, ladder.x)


## Breadth-first search from the goal, over intact ladders and girders that touch.
func _next_girder(geometry: LevelGeometry, from: int, goal: int) -> int:
	var seen: Array[int] = [goal]
	var queue: Array[int] = [goal]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		for other in geometry.girders.size():
			if other in seen or not _are_joined(geometry, current, other):
				continue
			if other == from:
				return current
			seen.append(other)
			queue.append(other)
	return LevelGeometry.NONE


func _are_joined(geometry: LevelGeometry, a: int, b: int) -> bool:
	var first := geometry.girders[a]
	var second := geometry.girders[b]
	var is_touching := first.end == second.start or second.end == first.start
	return is_touching or _ladder_between(geometry, a, b) != null


func _ladder_between(geometry: LevelGeometry, a: int, b: int) -> LadderSpan:
	for ladder in geometry.ladders:
		if not ladder.broken and [ladder.upper, ladder.lower] in [[a, b], [b, a]]:
			return ladder
	return null


func _walk_towards(player: Player, x: float) -> void:
	Input.action_press(&"move_right" if x > player.position.x else &"move_left")


func _release() -> void:
	for action in KeyBindings.ACTIONS:
		Input.action_release(action)
