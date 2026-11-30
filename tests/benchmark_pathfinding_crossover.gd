extends "res://tests/benchmark_generated_pathfinding.gd"

const CROSSOVER_REPEATS := 3

func benchmark() -> void:
	for seed_value in range(SEED, SEED + 10):
		TestDungeonFactory.rng.seed = seed_value
		var config: DungeonGenerationConfig = TestDungeonFactory.get_default_config().duplicate(true)
		config.skeleton_limit = 20
		var data := TestDungeonFactory.create_configured_dungeon(config)
		assert(data != null and not data.used_fallback and data.enemy_spawns.size() == 20)
		print("CROSSOVER_FLOOR ", JSON.stringify({"seed": seed_value, "rooms": data.rooms.size(), "ramps": data.ramp_segments.size(), "tiles": data.tiles.size()}))
		for interval in [4, 1]:
			for count in [5, 10, 15, 20]:
				benchmark_case(data, seed_value, count, interval, CROSSOVER_REPEATS)
	print("PASS: generated-floor crossover comparison; all movement steps match BFS")
	quit()
