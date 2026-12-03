extends SceneTree
## Normal-render scripted exploration/combat; no forced action completion.
const Helper = preload("res://tests/round_test_helper.gd")
const Species = preload("res://config/species/chimchar.tres")
const Profile = preload("res://config/pokemon_chimchar.tres")
const Ember = preload("res://config/moves/ember.tres")
const SAMPLE_SECONDS := 12.0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null:
		printerr("ERROR: a normal rendering device is required")
		quit(1)
		return
	root.size = Vector2i(1920, 1080)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var results := []
	for seed_value in range(5492026, 5492036):
		TestDungeonFactory.rng.seed = seed_value
		var main = load("res://scenes/main/demo_main.tscn").instantiate()
		# Frozen benchmark baseline is injected only by this offline fixture.
		main.enemy_local_flow = preload("res://tests/fixtures/pathfinding/original_local_flow.gd").new()
		main.animated_loading = false
		main.get_node("Player").species_data = Species
		main.get_node("Player/VisualController").profile = Profile
		main.enemy_spawn_table = null
		main.enemy_respawn_enabled = false
		root.add_child(main)
		Helper.complete_introduction(main)
		assert(main.enemies.size() == 5)
		main.turn_rng.seed = 82731
		main.player.invincible = true
		main.player.battle_state.moves.append(Ember)
		main.player.battle_state.remaining_pp.append(Ember.maximum_pp)
		main.player.battle_state.moves_changed.emit()
		for frame in range(45): await process_frame
		var intervals: Array[float] = []
		var gpu: Array[float] = []
		var visits := {main.player.grid_position: 1}
		var route_rng := RandomNumberGenerator.new()
		route_rng.seed = 9173
		var started := Time.get_ticks_usec()
		var last := started
		var next_action := started
		var moves := 0
		var attacks := 0
		while Time.get_ticks_usec() - started < SAMPLE_SECONDS * 1000000.0:
			await process_frame
			var now := Time.get_ticks_usec()
			intervals.append(float(now - last) / 1000.0)
			last = now
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			if now < next_action or not main.player.can_accept_movement(): continue
			next_action = now + 150000
			var target: Skeleton
			for enemy in main.enemies:
				if main.dungeon.can_traverse(main.player.grid_position, enemy.grid_position):
					target = enemy
					break
			if is_instance_valid(target):
				main.player.facing = target.grid_position - main.player.grid_position
				if main.player.battle_state.can_use_move(2): main.player.use_move(2)
				else: main.player.basic_attack()
				attacks += 1
				continue
			var directions: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
			var shift := route_rng.randi_range(0, 3)
			var best: Vector2i = main.player.grid_position
			var fewest := 2147483647
			for offset in range(4):
				var tile: Vector2i = main.player.grid_position + directions[(shift + offset) % 4]
				if main.is_enemy_occupied(tile) or tile == main.dungeon.stairs_position or not main.dungeon.can_traverse(main.player.grid_position, tile): continue
				var seen: int = visits.get(tile, 0)
				if seen < fewest:
					fewest = seen
					best = tile
			if best != main.player.grid_position:
				main.player.try_move(best - main.player.grid_position)
				moves += 1
				visits[best] = int(visits.get(best, 0)) + 1
		intervals.sort()
		var sum := 0.0
		var over := 0
		for value in intervals:
			sum += value
			if value > 16.667: over += 1
		var gpu_sum := 0.0
		for value in gpu: gpu_sum += value
		var result := {"seed": seed_value, "frames": intervals.size(), "mean_ms": sum / intervals.size(), "p95_ms": intervals[ceili(intervals.size() * 0.95) - 1], "max_ms": intervals.back(), "over_16_667": over, "gpu_mean_ms": gpu_sum / gpu.size(), "moves": moves, "attacks": attacks, "remaining_enemies": main.enemies.size(), "full_flow_builds": main.enemy_local_flow.full_builds}
		results.append(result)
		print("PLAYTEST ", JSON.stringify(result))
		main.free()
		await process_frame
	var file := FileAccess.open("/tmp/dungeon-local-flow-playtest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"engine": Engine.get_version_info().string, "display": DisplayServer.get_name(), "resolution": str(root.size), "seconds_per_map": SAMPLE_SECONDS, "results": results}, "\t"))
	print("PASS: ten normal-render local-flow samples")
	quit()
