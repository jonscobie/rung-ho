extends GutTest
## Checks the built-in levels as a set.

const HAZARD_SECONDS := 30
const MAX_HAZARDS := 25
const SAFE_START_DISTANCE := 100.0

var _levels: Array[LevelData] = []


func before_all() -> void:
	var library := LevelLibrary.new()
	for path in library.built_in_paths():
		_levels.append(library.load_level(path).level)


func test_there_are_ten_levels_with_distinct_titles() -> void:
	var titles: Dictionary[String, bool] = {}
	for level in _levels:
		titles[level.title] = true
	assert_eq(titles.size(), 10)


func test_each_level_is_harder_than_the_last() -> void:
	for index in range(1, _levels.size()):
		var easier := _levels[index - 1]
		var harder := _levels[index]
		assert_lt(harder.tuning.barrel_interval, easier.tuning.barrel_interval, harder.title)
		assert_gt(harder.tuning.barrel_speed, easier.tuning.barrel_speed, harder.title)
		assert_gte(harder.tuning.ladder_chance, easier.tuning.ladder_chance, harder.title)


func test_no_hazard_starts_beside_the_player() -> void:
	for level in _levels:
		var start := level.first_marker(MarkerData.Kind.PLAYER).position
		for kind: MarkerData.Kind in [MarkerData.Kind.FIREBALL, MarkerData.Kind.BOSS]:
			for marker in level.markers_of(kind):
				var distance := Vector2(start).distance_to(marker.position)
				assert_gt(distance, SAFE_START_DISTANCE, level.title)


func test_barrels_leave_the_screen_rather_than_piling_up() -> void:
	var worlds: Array[LevelWorld] = []
	for level in _levels:
		var world := LevelWorld.new()
		world.configure(level, 1)
		world.hide()  # Drawing is slow and does not affect the result.
		add_child_autofree(world)
		world.player.process_mode = Node.PROCESS_MODE_DISABLED
		worlds.append(world)
	await wait_physics_frames(HAZARD_SECONDS * 60)
	for index in worlds.size():
		var count := worlds[index].hazards().size()
		assert_between(count, 1, MAX_HAZARDS, _levels[index].title)
