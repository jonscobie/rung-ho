extends GutTest
## Drives the real player through the real physics with simulated input.

const FLOOR := 344.0
const UPPER := 288.0

var _world: LevelWorld


func after_each() -> void:
	for action in KeyBindings.ACTIONS:
		Input.action_release(action)


func _start(level: LevelData) -> Player:
	_world = LevelWorld.new()
	_world.configure(level, 1)
	watch_signals(_world)
	add_child_autofree(_world)
	return _world.player


func _add_barrel(x: float, direction: int, speed: float) -> Barrel:
	var level := TestLevels.two_floors()
	level.tuning.barrel_speed = speed
	level.tuning.ladder_chance = 0.0
	var barrel: Barrel = LevelWorld.BARREL.instantiate()
	barrel.motion = BarrelMotion.new(
		LevelGeometry.new(level),
		TestLevels.random(),
		level.tuning,
		Vector2(x, FLOOR - 2),
		direction
	)
	_world._add_hazard(barrel)
	return barrel


func test_walks_and_stays_on_the_floor() -> void:
	var player := _start(TestLevels.two_floors())
	await wait_physics_frames(10)
	assert_eq(player.state, Player.State.GROUND)
	Input.action_press(&"move_right")
	await wait_physics_frames(60)
	assert_almost_eq(player.position.x, 180.0, 4.0)
	assert_almost_eq(player.position.y, FLOOR, 1.0)


func test_follows_slopes_both_ways_without_leaving_the_ground() -> void:
	var level := LevelData.new()
	level.girders.append(GirderData.new(Vector2i(0, 200), Vector2i(200, 230)))
	level.girders.append(GirderData.new(Vector2i(200, 230), Vector2i(400, 200)))
	TestLevels.add_marker(level, MarkerData.Kind.PLAYER, 40, 200)
	var player := _start(level)
	await wait_physics_frames(10)
	Input.action_press(&"move_right")
	var airborne := 0
	while player.position.x < 380.0 and airborne == 0:
		await wait_physics_frames(1)
		airborne += int(player.is_airborne())
	assert_eq(airborne, 0)


func test_jump_height_and_landing() -> void:
	var player := _start(TestLevels.two_floors())
	await wait_physics_frames(10)
	Input.action_press(&"jump")
	var highest := player.position.y
	for _i in 60:
		await wait_physics_frames(1)
		highest = minf(highest, player.position.y)
	assert_between(FLOOR - highest, 18.0, 26.0)
	assert_eq(player.state, Player.State.GROUND)


func test_climbs_up_and_back_down() -> void:
	var player := _start(TestLevels.two_floors())
	player.position.x = 203.0
	await wait_physics_frames(10)
	Input.action_press(&"move_up")
	await wait_physics_frames(90)
	assert_almost_eq(player.position.y, UPPER, 1.5)
	assert_eq(player.state, Player.State.GROUND)
	Input.action_release(&"move_up")
	Input.action_press(&"move_down")
	await wait_physics_frames(90)
	assert_almost_eq(player.position.y, FLOOR, 1.5)
	assert_eq(player.state, Player.State.GROUND)


func test_falling_a_whole_floor_is_fatal() -> void:
	var player := _start(TestLevels.two_floors())
	player.position = Vector2(100, UPPER - 1)
	await wait_physics_frames(10)
	Input.action_press(&"move_left")
	await wait_physics_frames(90)
	assert_eq(player.state, Player.State.DYING)
	await wait_physics_frames(100)
	assert_signal_emit_count(_world, "player_died", 1)


func test_barrel_kills() -> void:
	var player := _start(TestLevels.two_floors())
	_add_barrel(200, -1, 90)
	await wait_physics_frames(90)
	assert_eq(player.state, Player.State.DYING)


func test_barrel_can_be_jumped_for_points() -> void:
	var player := _start(TestLevels.two_floors())
	var barrel := _add_barrel(200, -1, 90)
	while barrel.position.x > player.position.x + 24.0:
		await wait_physics_frames(1)
	Input.action_press(&"jump")
	await wait_physics_frames(60)
	assert_eq(player.state, Player.State.GROUND)
	assert_signal_emitted_with_parameters(_world, "points_scored", [100])


func test_hammer_is_collected_used_and_smashes() -> void:
	var level := TestLevels.two_floors()
	TestLevels.add_marker(level, MarkerData.Kind.HAMMER, 130, 344)
	var player := _start(level)
	Input.action_press(&"move_right")
	await wait_physics_frames(40)
	Input.action_release(&"move_right")
	assert_eq(player.hammer.phase, HammerState.Phase.CARRIED)
	var sprite: StripSprite = player.get_node("Sprite")
	assert_string_starts_with(sprite.animation, "player_carry_")
	Input.action_press(&"hammer")
	await wait_physics_frames(5)
	assert_eq(player.state, Player.State.HAMMER)
	Input.action_press(&"jump")
	await wait_physics_frames(5)
	assert_eq(player.state, Player.State.HAMMER, "Cannot jump with an active hammer")
	_add_barrel(300, -1, 60)
	await wait_physics_frames(180)
	assert_eq(player.state, Player.State.HAMMER)
	assert_signal_emitted_with_parameters(_world, "points_scored", [ScoreKeeper.SMASH_POINTS])


func test_reaching_the_goal_finishes_the_level() -> void:
	var player := _start(TestLevels.two_floors())
	player.position = Vector2(460, UPPER - 1)
	Input.action_press(&"move_right")
	await wait_physics_frames(40)
	assert_signal_emit_count(_world, "goal_reached", 1)


func test_boss_throws_barrels() -> void:
	var level := TestLevels.two_floors()
	TestLevels.add_marker(level, MarkerData.Kind.BOSS, 300, 288)
	_start(level)
	await wait_physics_frames(120)
	assert_eq(_world.hazards().size(), 1)


func test_running_out_of_time_is_fatal() -> void:
	var player := _start(TestLevels.two_floors())
	_world.expire()
	assert_eq(player.state, Player.State.DYING)


func test_boss_is_fatal_even_with_a_hammer() -> void:
	var level := TestLevels.two_floors()
	TestLevels.add_marker(level, MarkerData.Kind.BOSS, 160, 344)
	level.tuning.barrel_interval = 20.0
	var player := _start(level)
	player.hammer.pick_up()
	await wait_physics_frames(5)
	Input.action_press(&"hammer")
	Input.action_press(&"move_right")
	await wait_physics_frames(50)
	assert_eq(player.state, Player.State.DYING)
	assert_signal_not_emitted(_world, "points_scored")


func test_rides_a_lift_up_and_down() -> void:
	var level := TestLevels.two_floors()
	level.lifts.append(LiftData.new(40, 240, 344))
	level.markers[0].position.x = 40
	var player := _start(level)
	var highest := FLOOR
	var airborne := 0
	await wait_physics_frames(10)
	for _i in 60 * 8:
		await get_tree().physics_frame
		highest = minf(highest, player.position.y)
		airborne += int(player.is_airborne())
	assert_almost_eq(highest, 240.0, 1.5)
	assert_almost_eq(player.position.y, FLOOR, 1.5)
	assert_eq(airborne, 0, "Stays on the lift in both directions")


func test_jump_from_a_rising_lift_is_no_higher_than_usual() -> void:
	var level := TestLevels.two_floors()
	level.lifts.append(LiftData.new(40, 100, 344))
	level.markers[0].position.x = 40
	var player := _start(level)
	await wait_physics_frames(90)
	var from := player.position.y
	assert_lt(from, FLOOR - 5.0, "The lift is moving")
	Input.action_press(&"jump")
	var highest := from
	for _i in 40:
		await get_tree().physics_frame
		highest = minf(highest, player.position.y)
	assert_between(from - highest, 18.0, 26.0)


func test_jumps_onto_a_ladder_and_climbs_it() -> void:
	var player := _start(TestLevels.two_floors())
	player.position.x = 165.0
	await wait_physics_frames(10)
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	await wait_physics_frames(4)
	Input.action_press(&"move_up")
	while player.is_airborne():
		await get_tree().physics_frame
	assert_eq(player.state, Player.State.CLIMB)
	assert_eq(player.position.x, 200.0)
	assert_lt(player.position.y, FLOOR - 4.0, "Caught above the floor")
	Input.action_release(&"move_right")
	await wait_physics_frames(80)
	assert_almost_eq(player.position.y, UPPER, 1.5)


func test_jumps_past_a_ladder_when_not_climbing() -> void:
	var player := _start(TestLevels.two_floors())
	player.position.x = 175.0
	await wait_physics_frames(10)
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	await wait_physics_frames(50)
	assert_eq(player.state, Player.State.GROUND)
	assert_gt(player.position.x, 215.0)


func test_built_in_lift_links_floors_by_jumping_on_and_off() -> void:
	var level := LevelLibrary.new().load_level("res://levels/03_crooked_crane.json").level
	level.markers = level.markers.filter(
		func(marker: MarkerData) -> bool: return marker.kind == MarkerData.Kind.PLAYER
	)
	level.markers[0].position = Vector2i(272, 296)
	var player := _start(level)
	var lift: Lift = _world.get_children().filter(func(node: Node) -> bool: return node is Lift)[0]
	while lift.position.y > 306.0:
		await get_tree().physics_frame
	await _run_and_jump(player, 284.0)
	Input.action_release(&"move_right")
	assert_eq(player.state, Player.State.GROUND)
	assert_almost_eq(player.position.y, lift.position.y, 1.5, "Standing on the lift")
	while lift.position.y > 184.0:
		await get_tree().physics_frame
	await _run_and_jump(player, 330.0)
	assert_eq(player.state, Player.State.GROUND)
	assert_gt(player.position.x, 352.0)
	assert_almost_eq(player.position.y, 188.0, 3.0, "Standing on the upper girder")


func _run_and_jump(player: Player, from_x: float) -> void:
	Input.action_press(&"move_right")
	while player.position.x < from_x:
		await get_tree().physics_frame
	Input.action_press(&"jump")
	await wait_physics_frames(3)
	Input.action_release(&"jump")
	while player.is_airborne():
		await get_tree().physics_frame


func test_belt_carries_a_standing_player() -> void:
	var level := TestLevels.two_floors()
	level.girders[0].surface = GirderData.Surface.BELT_RIGHT
	var player := _start(level)
	await wait_physics_frames(10)
	var from := player.position.x
	for _i in 60:
		await get_tree().physics_frame
	assert_almost_eq(player.position.x - from, GirderData.BELT_SPEED, 2.0)
	assert_eq(player.state, Player.State.GROUND)


func test_crumbling_girder_drops_the_player() -> void:
	var level := TestLevels.two_floors()
	level.girders.append(
		GirderData.new(Vector2i(80, 312), Vector2i(120, 312), GirderData.Surface.CRUMBLING)
	)
	level.markers[0].position.y = 312
	var player := _start(level)
	await wait_physics_frames(10)
	assert_almost_eq(player.position.y, 312.0, 1.5)
	await wait_physics_frames(90)
	assert_almost_eq(player.position.y, FLOOR, 1.5)
	assert_eq(player.state, Player.State.GROUND)
