extends SceneTree
## Same predetermined player route for both policies, with five live blockers.
## Stop at first contact so the player never walks through an enemy to keep
## the route fixed. This measures first encounter, not all-enemy arrivals.
const OriginalFlow = preload("res://tests/fixtures/pathfinding/original_local_flow.gd")
const LocalFlow = preload("res://scripts/enemies/enemy_local_flow.gd")
const LIMIT := 100
const DIRECTIONS = [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP]

func _initialize() -> void: call_deferred("run")

func player_route(data: DungeonData, interval: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var player := data.player_spawn
	var visits := {player:1}
	var rng := RandomNumberGenerator.new()
	rng.seed = 9173
	for phase in range(1,LIMIT+1):
		if interval > 0 and phase > 1 and (phase-1)%interval == 0:
			var shift := rng.randi_range(0,3)
			var best := player
			var least := 2147483647
			for offset in range(4):
				var next: Vector2i = player+DIRECTIONS[(shift+offset)%4]
				if next == data.stairs_position or not data.can_traverse(player,next): continue
				var count: int = visits.get(next,0)
				if count < least:
					best = next
					least = count
			if best != player:
				player = best
				visits[player] = int(visits.get(player,0))+1
		result.append(player)
	return result

func simulate(data: DungeonData, route: Array[Vector2i], targeted: bool, paced: bool) -> Dictionary:
	var flow = LocalFlow.new() if targeted else OriginalFlow.new()
	var positions: Array[Vector2i] = data.enemy_spawns.duplicate()
	var occupied := {}
	var actors: Array[Skeleton] = []
	for i in range(5):
		occupied[positions[i]] = i
		var actor := Skeleton.new()
		actor.dungeon_data = data
		actor.movement_rng.seed = 61000+i
		actors.append(actor)
	var order_rng := RandomNumberGenerator.new()
	order_rng.seed = 82731
	var player := data.player_spawn
	var player_prefix: Array[Vector2i] = [player]
	var contact := -1
	var contact_source := "none"
	var moves := 0
	var phase_positions: Array = [positions.duplicate()]
	for phase in range(LIMIT+1):
		if phase > 0:
			var next := route[phase-1]
			assert(next == player or data.can_traverse(player,next))
			assert(not occupied.has(next), "Fixed route attempted to pass through an enemy before first contact")
			player = next
			player_prefix.append(player)
		for position in positions:
			if data.can_traverse(position,player): contact = phase
		if contact >= 0:
			contact_source = "initial" if phase == 0 else "player_step"
			break
		if phase == 0: continue
		var distances: Dictionary = flow.get_distances(data,player)
		var order := range(5)
		for i in range(4,0,-1):
			var j := order_rng.randi_range(0,i)
			var temp = order[i]
			order[i] = order[j]
			order[j] = temp
		for i in order:
			var current := positions[i]
			actors[i].grid_position = current
			var preferred := actors[i].local_flow_step(player,occupied,distances)
			var next := actors[i].distant_step(preferred,player,occupied,distances,5) if paced else preferred
			assert(next == current or (next != player and not occupied.has(next) and data.can_traverse(current,next)))
			if next != current:
				occupied.erase(current)
				occupied[next] = i
				positions[i] = next
				actors[i].local_previous_tile = current
				actors[i].local_has_previous = true
				moves += 1
			if data.can_traverse(positions[i],player):
				contact = phase
				contact_source = "enemy_move"
				break
		phase_positions.append(positions.duplicate())
		if contact >= 0: break
	for actor in actors: actor.free()
	return {"first_contact":contact,"contact_source":contact_source,"moves":moves,"player_prefix":player_prefix,"enemy_phase_positions":phase_positions}

func run() -> void:
	var cases: Array = []
	var identities := {}
	for path in ["res://docs/targeted_local_pursuit_results.json","res://docs/targeted_local_additional_20_results.json"]:
		var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for item in source.cases: identities[int(item.seed)] = item.topology_sha256
	for seed_value in range(5492026,5492056):
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_configured_dungeon(load("res://config/standard_generation.tres"),1)
		assert(data.enemy_spawns.size() == 5 and not data.used_fallback)
		var generation_rng: int = TestDungeonFactory.rng.state
		var tiles: Array[String] = []
		for tile: Vector2i in data.tiles: tiles.append("%d,%d:%d:%d" % [tile.x,tile.y,data.get_tile(tile),data.get_elevation(tile)])
		tiles.sort()
		assert("|".join(tiles).sha256_text() == identities[seed_value])
		for workload in [{"name":"stationary_preferred","interval":0},{"name":"move_every_4","interval":4},{"name":"move_every_1","interval":1}]:
			var route := player_route(data,workload.interval)
			var original := simulate(data,route,false,workload.interval>0)
			var targeted := simulate(data,route,true,workload.interval>0)
			assert(original == simulate(data,route,false,workload.interval>0))
			assert(targeted == simulate(data,route,true,workload.interval>0))
			var common: int = mini(original.player_prefix.size(),targeted.player_prefix.size())
			assert(original.player_prefix.slice(0,common) == targeted.player_prefix.slice(0,common))
			cases.append({"seed":seed_value,"workload":workload.name,"route":route,"original":original,"targeted":targeted})
		assert(TestDungeonFactory.rng.state == generation_rng)
		print("CONTROLLED seed=",seed_value)
		await process_frame
	var output_path := "res://docs/targeted_fixed_route_30_results.json"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="): output_path = argument.trim_prefix("--output=")
	var output := FileAccess.open(output_path,FileAccess.WRITE)
	assert(output != null)
	output.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"maps":30,"phase_limit":LIMIT,"cases":cases},"\t"))
	output.close()
	print("PASS: thirty identical-route five-enemy first-contact comparisons, three workloads, deterministic replay, legal occupancy and matching map hashes")
	quit()
