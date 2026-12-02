extends SceneTree
const Helper = preload("res://tests/round_test_helper.gd")

func _initialize() -> void: call_deferred("validate")

func validate() -> void:
	TestDungeonFactory.rng.seed = 5492026
	var main = load("res://scenes/main/main.tscn").instantiate()
	main.regular_enemies_enabled = false
	root.add_child(main)
	Helper.complete_introduction(main)
	main._schedule_next_floor() # Headless does not schedule automatically.
	var prep = load("res://scripts/core/next_floor_preparation.gd").new()
	prep.main = main
	main.add_child(prep)
	main.next_floor_preparation = prep
	var old_renderer = main.dungeon_renderer
	var old_data = main.dungeon
	var before: int = TestDungeonFactory.rng.state
	var statistics: Dictionary = TestDungeonFactory.last_statistics.duplicate(true)
	await check_budget(main)
	prep.prime()
	assert(prep.renderer.background_structure_planned and prep.renderer.get_child_count() == 0)
	assert(TestDungeonFactory.rng.state == before and TestDungeonFactory.last_statistics == statistics)
	await prep.prepare()
	assert(prep.is_prepared and not prep.building)
	assert(TestDungeonFactory.rng.state == before and TestDungeonFactory.last_statistics == statistics)
	assert(main.dungeon == old_data and main.dungeon_renderer == old_renderer and old_renderer.visible)
	assert(not prep.renderer.visible and not is_instance_valid(prep.renderer.snowfall))
	var future = prep.renderer
	var data = prep.data
	var expected = TestDungeonFactory.create_test_dungeon()
	assert(expected.tiles == data.tiles and expected.elevations == data.elevations and expected.player_spawn == data.player_spawn and expected.stairs_position == data.stairs_position)
	assert(TestDungeonFactory.rng.state == prep.rng_after)
	TestDungeonFactory.rng.state = before
	assert(prep.matches(2))
	main.floor_number = 2
	main.load_test_floor()
	assert(main._used_prepared_floor and main.dungeon == data and main.dungeon_renderer == future)
	assert(main.player.dungeon_renderer == future and future.visible and future.get_parent() == main)
	assert(main.get_node("DungeonRenderer") == future and not prep.is_prepared)
	assert(main.dungeon_renderer.geometry_diagnostics.unresolved.is_empty())
	# Incremental construction must preserve the ordinary renderer's output.
	var visual_signature := signature(main.dungeon_renderer)
	assert(main.dungeon_renderer.render_dungeon(data))
	assert(signature(main.dungeon_renderer) == visual_signature)
	# Settings changes invalidate the cache and restore ordinary construction.
	await prep.prepare()
	assert(prep.is_prepared)
	assert(prep.destination == 3 and prep.data.enemy_spawns.size() == 7)
	var live_state: int = TestDungeonFactory.rng.state
	var expected_winter := TestDungeonFactory.create_test_dungeon(-1,Vector2i.ZERO,main.generation_config,3)
	assert(expected_winter.enemy_spawns == prep.data.enemy_spawns)
	assert(TestDungeonFactory.rng.state == prep.rng_after)
	TestDungeonFactory.rng.state = live_state
	main.dungeon_renderer.floor_visual_seed += 1
	assert(not prep.matches(3))
	assert(prep.take(3).is_empty() and not prep.is_prepared)
	# Disable, restart and cancellation during a staged build release the cache.
	await prep.prepare()
	main.next_floor_preparation_enabled = false
	assert(prep.take(3).is_empty())
	main.next_floor_preparation_enabled = true
	prep.prepare()
	assert(prep.building)
	prep.cancel()
	while prep.building: await process_frame
	assert(not prep.is_prepared and prep.renderer == null)
	await prep.prepare()
	main.start_new_run()
	Helper.complete_introduction(main)
	assert(not prep.is_prepared and prep.renderer == null and not main._used_prepared_floor)
	main.free()
	await process_frame
	print("PASS: prepared floor reuse, hidden scenery, exact generation/RNG, settings invalidation, toggle, restart and in-flight cancellation")
	quit()


func check_budget(main: Node3D) -> void:
	var budget = load("res://scripts/core/floor_build_budget.gd").new()
	budget.main = main
	budget.rest_frames = 1
	budget.idle_usec = 0
	main.player.set_process(false)
	main.resolving_turn = true
	var state := {"done": false, "allowed": false}
	checkpoint(budget, state)
	for frame in range(3): await process_frame
	assert(not state.done and budget.slices == 0)
	main.resolving_turn = false
	main.player.held_action = &"move_right"
	for frame in range(3): await process_frame
	assert(not state.done and budget.slices == 0)
	main.player.held_action = &""
	for frame in range(2): await process_frame
	assert(state.done and state.allowed and budget.slices == 1)
	main.resolving_turn = true
	state = {"done": false, "allowed": true}
	checkpoint(budget, state)
	await process_frame
	budget.cancelled = true
	for frame in range(2): await process_frame
	assert(state.done and not state.allowed)
	main.resolving_turn = false
	main.player.set_process(true)


func checkpoint(budget: RefCounted, state: Dictionary) -> void:
	state.allowed = await budget.checkpoint(true)
	state.done = true


func signature(renderer: DungeonRenderer) -> Array:
	var visuals: Array = []
	for visual in renderer.fog_visuals:
		visuals.append([visual.purpose, visual.owner, visual.mesh.transform * visual.mesh.get_aabb()])
	var foliage: Array = []
	var scenery := renderer.out_of_bounds_scenery
	if scenery != null:
		for child in scenery.get_children():
			if child is OutOfBoundsFoliage: foliage = child.placements.duplicate(true)
	return [visuals, foliage, scenery.diagnostics.duplicate(true) if scenery != null else {}]
