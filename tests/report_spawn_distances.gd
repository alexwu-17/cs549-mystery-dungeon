extends SceneTree
## Data-only report. --seeds=1,2,... replays a saved sample; otherwise draw 10 seeds.
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var seeds: Array[int] = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			for value in arg.trim_prefix("--seeds=").split(","): seeds.append(int(value))
	if seeds.is_empty():
		var sample_rng := RandomNumberGenerator.new()
		sample_rng.randomize()
		while seeds.size() < 10:
			var candidate := sample_rng.randi_range(1,2147483646)
			if not seeds.has(candidate): seeds.append(candidate)
	var rows: Array = []
	var csv := "seed,enemy_count,spawn_order,distinct_room_pass,room_id,player_x,player_y,enemy_x,enemy_y,path_distance\n"
	for seed_value in seeds:
		var first: DungeonData
		for count in [5,7]:
			TestDungeonFactory.rng.seed = seed_value
			var data := TestDungeonFactory.create_test_dungeon(-1,Vector2i.ZERO,null,1 if count == 5 else 3)
			assert(data.enemy_spawns.size() == count)
			if count == 5: first = data
			else:
				assert(data.tiles == first.tiles and data.room_elevations == first.room_elevations)
				assert(data.player_spawn == first.player_spawn and data.stairs_position == first.stairs_position)
			var flow := EnemyFlowMap.build(data,data.player_spawn)
			var distances: Array[int] = []
			var spawns: Array = []
			for index in range(count):
				var tile: Vector2i = data.enemy_spawns[index]
				assert(flow.has(tile))
				var distance: int = flow[tile]
				distances.append(distance)
				var distinct := index < mini(4 if count == 5 else 5,data.rooms.size())
				spawns.append({"order":index+1,"room":data.get_room_id(tile),"tile":[tile.x,tile.y],"distance":distance,"distinct_room_pass":distinct})
				csv += "%d,%d,%d,%s,%d,%d,%d,%d,%d,%d\n" % [seed_value,count,index+1,str(distinct).to_lower(),data.get_room_id(tile),data.player_spawn.x,data.player_spawn.y,tile.x,tile.y,distance]
			distances.sort()
			rows.append({"seed":seed_value,"enemy_count":count,"rooms":data.rooms.size(),"player":[data.player_spawn.x,data.player_spawn.y],"distances_sorted":distances,"spawns":spawns,"fallback":TestDungeonFactory.last_statistics.get("fallback",false)})
	var report := {"engine":Engine.get_version_info().string,"map":"standard_generation.tres (42x32)","method":"10 randomly drawn seeds, reset generation RNG for each 5/7 comparison; identical layout/player/stairs verified. Exact initial terrain BFS path distances, including ramp traversal; no actor occupancy or simulated movement. 5 enemies: four distinct rooms plus one random; 7: five distinct rooms plus two random. Lists sorted nearest to farthest.","seeds":seeds,"rows":rows}
	FileAccess.open("res://docs/spawn_distance_sample_10_seeds.json",FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	FileAccess.open("res://docs/spawn_distance_sample_10_seeds.csv",FileAccess.WRITE).store_string(csv)
	for row in rows: print("SPAWN_DISTANCE ",row.seed," n=",row.enemy_count," ",row.distances_sorted)
	print("PASS: paired 5/7 spawn-distance sample saved; identical layouts and valid reachable spawns")
	quit()
