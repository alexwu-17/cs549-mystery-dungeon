extends SceneTree
## Paired grid simulations. Timers cover field queries and movement selection,
## never generation, shuffling, occupancy updates or reference validation.
const LocalFlow = preload("res://scripts/enemies/enemy_local_flow.gd")
const OriginalFlow = preload("res://tests/fixtures/pathfinding/original_local_flow.gd")
const HistoricalEnemy = preload("res://tests/fixtures/pathfinding/exact_flow_enemy.gd")
const Cache = preload("res://tests/fixtures/pathfinding/exact_flow_cache.gd")
const Flow = preload("res://scripts/enemies/enemy_flow_map.gd")
const LIMIT := 100
const REPEATS := 6
const DIRECTIONS = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const OUTPUT := "res://docs/exact_local_pursuit_results.json"
var compare_departed := false

class MeasuredEnemy extends HistoricalEnemy:
	var bfs_calls := 0
	func next_step_toward(goal: Vector2i, occupied: Dictionary) -> Vector2i:
		bfs_calls += 1
		return super.next_step_toward(goal, occupied)

func _initialize() -> void: call_deferred("run")

func simulate(data: DungeonData, use_local: bool, interval: int, paced: bool) -> Dictionary:
	var positions: Array[Vector2i] = data.enemy_spawns.duplicate()
	var occupied := {}
	var actors: Array[MeasuredEnemy] = []
	var paths: Array = []
	var arrival: Array[int] = []
	var player := data.player_spawn
	var player_path: Array[Vector2i] = [player]
	var visits := {player:1}
	for i in range(positions.size()):
		occupied[positions[i]] = i
		var actor := MeasuredEnemy.new()
		actor.dungeon_data = data
		actor.movement_rng.seed = 61000+i
		actors.append(actor)
		paths.append([positions[i]])
		arrival.append(0 if data.can_traverse(positions[i],player) else -1)
	var reference := Skeleton.new()
	reference.dungeon_data = data
	var shuffle_rng := RandomNumberGenerator.new()
	shuffle_rng.seed = 82731
	var route_rng := RandomNumberGenerator.new()
	route_rng.seed = 9173
	var local = LocalFlow.new() if compare_departed and not use_local else OriginalFlow.new()
	var cache = Cache.new()
	var samples: Array[float] = []
	var moves := 0
	var player_moves := 0
	var adjacent_phases := 0
	var waits_with_route := 0
	var idle_phases := 0
	var stale_entries := 0
	var compared_entries := 0
	var first_four := -1
	var max_refresh_cells := 0
	var max_refresh_explored := 0
	var departed_compared := 0
	var departed_incorrect := 0
	var departed_missing := 0
	var prior_player := player
	var stopped := "limit"
	for phase in range(1,LIMIT+1):
		if interval > 0 and phase > 1 and (phase-1) % interval == 0:
			var shift := route_rng.randi_range(0,3)
			var best := player
			var least := 2147483647
			for offset in range(4):
				var tile: Vector2i = player+DIRECTIONS[(shift+offset)%4]
				if occupied.has(tile) or tile == data.stairs_position or not data.can_traverse(player,tile): continue
				var visited: int = visits.get(tile,0)
				if visited < least:
					best = tile
					least = visited
			if best != player:
				player = best
				visits[player] = int(visits.get(player,0))+1
				player_moves += 1
		player_path.append(player)
		var started := Time.get_ticks_usec()
		var distances: Dictionary = local.get_distances(data,player) if use_local or compare_departed else cache.get_distances(data,player)
		var elapsed := Time.get_ticks_usec()-started
		max_refresh_cells = maxi(max_refresh_cells,local.last_local_refresh_cells)
		max_refresh_explored = maxi(max_refresh_explored,local.last_refresh_explored)
		var truth := Flow.build(data,player)
		for tile in truth:
			if compare_departed and not use_local:
				assert(distances.has(tile), "Targeted refresh made a reachable tile unknown")
			compared_entries += 1
			if distances.get(tile,-1) != truth[tile]: stale_entries += 1
		if not use_local and not compare_departed: assert(distances == truth, "Exact field retained stale distances")
		if prior_player != player:
			var old_region := Rect2i(prior_player-Vector2i(2,2),Vector2i(5,5))
			var new_region := Rect2i(player-Vector2i(2,2),Vector2i(5,5))
			for tile in truth:
				if compare_departed and not use_local and (old_region.has_point(tile) or new_region.has_point(tile)):
					assert(distances.get(tile,-1) == truth[tile], "Targeted refresh lost or mismeasured a reachable local tile")
				if not old_region.has_point(tile) or new_region.has_point(tile): continue
				departed_compared += 1
				if not distances.has(tile): departed_missing += 1
				if distances.get(tile,-1) != truth[tile]: departed_incorrect += 1
		prior_player = player
		var order := range(positions.size())
		for i in range(order.size()-1,0,-1):
			var j := shuffle_rng.randi_range(0,i)
			var temp = order[i]
			order[i] = order[j]
			order[j] = temp
		var moved := false
		for i in order:
			var current := positions[i]
			if data.can_traverse(current,player):
				if arrival[i] < 0: arrival[i] = phase
				continue
			actors[i].grid_position = current
			reference.grid_position = current
			var expected := reference.next_step_toward(player,occupied)
			started = Time.get_ticks_usec()
			var preferred: Vector2i = actors[i].local_flow_step(player,occupied,distances) if use_local or compare_departed else actors[i].flow_step_toward(player,occupied,distances)
			var next := actors[i].distant_step(preferred,player,occupied,distances,positions.size()) if paced else preferred
			elapsed += Time.get_ticks_usec()-started
			if not use_local and not compare_departed: assert(preferred == expected, "Exact preferred step differs from occupancy-aware BFS")
			assert(next == current or (data.can_traverse(current,next) and not occupied.has(next) and next != player))
			if next == current:
				if expected != current: waits_with_route += 1
			else:
				actors[i].local_previous_tile = current
				actors[i].local_has_previous = true
				occupied.erase(current)
				occupied[next] = i
				positions[i] = next
				paths[i].append(next)
				moves += 1
				moved = true
				if arrival[i] < 0 and data.can_traverse(next,player): arrival[i] = phase
		samples.append(elapsed/1000.0)
		var adjacent := 0
		for position in positions:
			if data.can_traverse(position,player): adjacent += 1
		adjacent_phases += adjacent
		if adjacent == 4 and first_four < 0: first_four = phase
		if not moved:
			idle_phases += 1
			if interval == 0:
				stopped = "no_progress"
				break
	var terminal_distances: Array[int] = []
	var final_truth := Flow.build(data,player)
	var adjacent := 0
	var bfs_calls := 0
	for i in range(positions.size()):
		terminal_distances.append(int(final_truth.get(positions[i],-1)))
		if data.can_traverse(positions[i],player): adjacent += 1
		bfs_calls += actors[i].bfs_calls
		actors[i].free()
	reference.free()
	if compare_departed: assert(bfs_calls == 0, "Local comparison unexpectedly used exact enemy fallback")
	var result := {"phases":samples.size(),"stop":stopped,"moves":moves,"player_moves":player_moves,"final_adjacent":adjacent,"ever_adjacent":arrival.filter(func(value): return value >= 0).size(),"arrival_phases":arrival,"first_four_adjacent_phase":first_four,"adjacent_enemy_phases":adjacent_phases,"idle_phases":idle_phases,"waits_with_available_route":waits_with_route,"terminal_distances":terminal_distances,"full_builds":local.full_builds if use_local or compare_departed else cache.build_count,"fallback_bfs_calls":bfs_calls,"stale_entries":stale_entries,"compared_entries":compared_entries,"paths":paths,"player_path":player_path,"max_refresh_cells":max_refresh_cells,"departed_compared":departed_compared,"departed_incorrect":departed_incorrect,"departed_missing":departed_missing}
	result["trajectory_hash"] = JSON.stringify(result).sha256_text()
	result["max_refresh_explored"] = max_refresh_explored
	result["phase_samples_ms"] = samples
	return result

func stats(samples: Array) -> Dictionary:
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	for value in sorted: total += value
	return {"mean_ms":total/sorted.size(),"median_ms":sorted[sorted.size()/2],"p95_ms":sorted[ceili(sorted.size()*0.95)-1],"samples":sorted.size()}

func run() -> void:
	if "--departed" in OS.get_cmdline_user_args():
		push_error("The restricted-union method was removed. Use --targeted for route-complete local refresh.")
		quit(1)
		return
	compare_departed = "--targeted" in OS.get_cmdline_user_args()
	var variant := "targeted" if compare_departed else "exact"
	var seed_start := 5492026
	var map_count := 10
	var requested_output := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed-start="): seed_start = int(argument.get_slice("=",1))
		if argument.begins_with("--maps="): map_count = int(argument.get_slice("=",1))
		if argument.begins_with("--output="): requested_output = argument.trim_prefix("--output=")
	assert(map_count > 0)
	var cases: Array = []
	for seed_value in range(seed_start,seed_start+map_count):
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_configured_dungeon(load("res://config/standard_generation.tres"),1)
		assert(data != null and not data.used_fallback and data.enemy_spawns.size() == 5)
		var generation_rng: int = TestDungeonFactory.rng.state
		var tiles: Array[String] = []
		for tile: Vector2i in data.tiles: tiles.append("%d,%d:%d:%d" % [tile.x,tile.y,data.get_tile(tile),data.get_elevation(tile)])
		tiles.sort()
		for workload in [{"name":"stationary_preferred","interval":0,"paced":false},{"name":"move_every_4","interval":4,"paced":true},{"name":"move_every_1","interval":1,"paced":true}]:
			var baseline: Array = [simulate(data,true,workload.interval,workload.paced),simulate(data,false,workload.interval,workload.paced)]
			var phase_samples: Array = [[],[]]
			var run_samples: Array = [[],[]]
			for repetition in range(REPEATS):
				for index in ([0,1] if repetition%2 == 0 else [1,0]):
					var result := simulate(data,index == 0,workload.interval,workload.paced)
					assert(result.trajectory_hash == baseline[index].trajectory_hash, "Non-deterministic replay")
					phase_samples[index].append_array(result.phase_samples_ms)
					var total := 0.0
					for value in result.phase_samples_ms: total += value
					run_samples[index].append(total)
			for index in range(2):
				baseline[index].erase("phase_samples_ms")
				baseline[index]["phase_timing"] = stats(phase_samples[index])
				baseline[index]["run_timing"] = stats(run_samples[index])
				baseline[index]["raw_phase_samples_ms"] = phase_samples[index]
				baseline[index]["raw_run_totals_ms"] = run_samples[index]
			if compare_departed and workload.interval == 0:
				assert(baseline[0].trajectory_hash == baseline[1].trajectory_hash)
			if compare_departed and seed_value == 5492030 and workload.interval == 1:
				assert(baseline[0].arrival_phases[0] == 19 and baseline[1].arrival_phases[0] == 19, "39-turn regression returned")
			var case_result := {"seed":seed_value,"workload":workload.name,"topology_sha256":"|".join(tiles).sha256_text(),"rooms":data.rooms.size(),"ramps":data.ramp_segments.size(),"tiles":data.tiles.size(),"local":baseline[0]}
			case_result[variant] = baseline[1]
			cases.append(case_result)
			print("CASE seed=",seed_value," workload=",workload.name," local_ms=",baseline[0].phase_timing.mean_ms," ",variant,"_ms=",baseline[1].phase_timing.mean_ms," adjacent=",baseline[0].final_adjacent,"/",baseline[1].final_adjacent)
		assert(TestDungeonFactory.rng.state == generation_rng, "Pursuit consumed generation RNG")
		await process_frame
	var output := {"engine":Engine.get_version_info().string,"os":OS.get_name(),"processor":OS.get_processor_name(),"seed_start":seed_start,"maps":map_count,"enemies":5,"phase_limit":LIMIT,"warmups":1,"repeats":REPEATS,"order_seed":82731,"route_seed":9173,"movement_seed_base":61000,"cases":cases}
	var output_path := "res://docs/targeted_local_pursuit_results.json" if compare_departed else OUTPUT
	if not requested_output.is_empty(): output_path = requested_output
	var file := FileAccess.open(output_path,FileAccess.WRITE)
	assert(file != null)
	file.store_string(JSON.stringify(output,"\t"))
	file.close()
	print("PASS: ",map_count," paired maps, stationary and two moving-target workloads, deterministic repeats, legal sequential occupancy and unchanged generation RNG; comparison=",variant,"; ",output_path)
	quit()
