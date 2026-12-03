extends SceneTree
const OriginalFlow = preload("res://tests/fixtures/pathfinding/original_local_flow.gd")
const LocalFlow = preload("res://scripts/enemies/enemy_local_flow.gd")
const INPUT = "res://docs/targeted_local_pursuit_results.json"
const OUTPUT = "res://docs/targeted_refresh_timing_results.json"
func _initialize(): call_deferred("run")
func measure(data: DungeonData, goals: Array, departed: bool) -> Array:
	var flow = LocalFlow.new() if departed else OriginalFlow.new()
	var samples: Array = []
	for value in goals:
		var coords: Array = value.trim_prefix("(").trim_suffix(")").split(",")
		var goal := Vector2i(int(coords[0]),int(coords[1]))
		var start := Time.get_ticks_usec()
		flow.get_distances(data,goal)
		samples.append(float(Time.get_ticks_usec()-start)/1000.0)
	return samples
func stats(samples: Array) -> Dictionary:
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	for value in samples: total += value
	return {"mean_ms":total/samples.size(),"median_ms":sorted[sorted.size()/2],"p95_ms":sorted[ceili(sorted.size()*0.95)-1],"samples":samples}
func run():
	var input_path := INPUT
	var output_path := OUTPUT
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--input="): input_path = argument.trim_prefix("--input=")
		if argument.begins_with("--output="): output_path = argument.trim_prefix("--output=")
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(input_path))
	var cases: Array = []
	for seed_value in range(int(source.seed_start),int(source.seed_start)+int(source.maps)):
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_configured_dungeon(load("res://config/standard_generation.tres"),1)
		for item in source.cases:
			if int(item.seed) != seed_value: continue
			var tiles: Array[String] = []
			for tile: Vector2i in data.tiles: tiles.append("%d,%d:%d:%d" % [tile.x,tile.y,data.get_tile(tile),data.get_elevation(tile)])
			tiles.sort()
			assert("|".join(tiles).sha256_text() == item.topology_sha256)
			var goals: Array = item.local.player_path.duplicate()
			goals.pop_front() # Initial path entry precedes the first measured phase.
			measure(data,goals,false)
			measure(data,goals,true)
			var samples: Array = [[],[]]
			for repetition in range(6):
				for index in ([0,1] if repetition%2 == 0 else [1,0]):
					samples[index].append_array(measure(data,goals,index == 1))
			cases.append({"seed":seed_value,"workload":item.workload,"original":stats(samples[0]),"targeted":stats(samples[1])})
		print("FIELD TIMING seed=",seed_value)
		await process_frame
	assert(cases.size() == int(source.maps)*3)
	var output := FileAccess.open(output_path,FileAccess.WRITE)
	output.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"repeats":6,"cases":cases},"\t"))
	output.close()
	print("PASS: paired refresh-only timing on identical target histories for ",source.maps," maps and three workloads")
	quit()
