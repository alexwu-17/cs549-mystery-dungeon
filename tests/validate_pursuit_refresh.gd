extends SceneTree
const Flow = preload("res://scripts/enemies/enemy_flow_map.gd")
const Helper = preload("res://tests/round_test_helper.gd")
func _initialize() -> void: call_deferred("validate")
func validate() -> void:
	for mode in ["main","demo_main","limit_testing_main"]:
		var main = load("res://scenes/main/%s.tscn" % mode).instantiate()
		main.animated_loading = false
		main.next_floor_preparation_enabled = false
		root.add_child(main)
		Helper.complete_introduction(main)
		var data := DungeonData.new()
		for y in range(7):
			for x in range(12): data.set_tile(Vector2i(x,y),DungeonData.TileType.FLOOR)
		main.dungeon = data
		main.player.grid_position = Vector2i(5,3)
		var generation_rng: int = TestDungeonFactory.rng.state
		var turn_rng: int = main.turn_rng.state
		var movement_rng: int = main.enemies[0].movement_rng.state
		assert(main._get_enemy_flow_distances() == Flow.build(data,main.player.grid_position))
		var builds: int = main.enemy_local_flow.full_builds
		main._get_enemy_flow_distances()
		assert(main.enemy_local_flow.full_builds == builds)
		main.player.grid_position = Vector2i(6,3)
		var updated: Dictionary = main._get_enemy_flow_distances()
		assert(updated[Vector2i(3,3)] == 3 and updated[Vector2i(0,3)] == 5)
		assert(main.enemy_local_flow.last_local_refresh_cells == 30)
		assert(main.enemy_local_flow.full_builds == builds)
		data.remove_tile(Vector2i(4,3))
		assert(main._get_enemy_flow_distances() == Flow.build(data,main.player.grid_position))
		assert(main.enemy_local_flow.full_builds == builds+1)
		assert(TestDungeonFactory.rng.state == generation_rng and main.turn_rng.state == turn_rng)
		assert(main.enemies[0].movement_rng.state == movement_rng)
		main.queue_free()
		await process_frame
	print("PASS: sole targeted refresh in all inherited modes, stationary/distant caching, departing strip, topology invalidation and unchanged RNG")
	quit()
