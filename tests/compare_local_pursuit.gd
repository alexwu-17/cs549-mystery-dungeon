extends SceneTree
const LocalFlow = preload("res://tests/fixtures/pathfinding/original_local_flow.gd")
const ExactFlow = preload("res://scripts/enemies/enemy_flow_map.gd")
const LIMIT := 100

func _initialize() -> void:
	call_deferred("run")

func simulate(data: DungeonData, local: bool) -> Dictionary:
	var positions: Array[Vector2i] = data.enemy_spawns.duplicate()
	var occupied := {}
	var actors: Array[Skeleton] = []
	var paths: Array = []
	var arrival: Array[int] = []
	for i in range(5):
		occupied[positions[i]] = i
		var enemy := Skeleton.new()
		enemy.dungeon_data = data
		actors.append(enemy)
		paths.append([positions[i]])
		arrival.append(0 if data.can_traverse(positions[i], data.player_spawn) else -1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 82731
	var flow = LocalFlow.new()
	var total_usec := 0
	var moves := 0
	var rounds := 0
	var stopped := "limit"
	for round_index in range(LIMIT):
		rounds += 1
		var start := Time.get_ticks_usec()
		var distances: Dictionary = flow.get_distances(data, data.player_spawn) if local else {}
		total_usec += Time.get_ticks_usec() - start
		var order := range(5)
		for i in range(4, 0, -1):
			var j := rng.randi_range(0, i)
			var temp = order[i]
			order[i] = order[j]
			order[j] = temp
		var moved := false
		for i in order:
			var current := positions[i]
			if data.can_traverse(current, data.player_spawn): continue
			actors[i].grid_position = current
			start = Time.get_ticks_usec()
			var next: Vector2i = actors[i].local_flow_step(data.player_spawn, occupied, distances) if local else actors[i].next_step_toward(data.player_spawn, occupied)
			total_usec += Time.get_ticks_usec() - start
			assert(next == current or (data.can_traverse(current, next) and not occupied.has(next) and next != data.player_spawn))
			if next != current:
				actors[i].local_previous_tile = current
				actors[i].local_has_previous = true
				occupied.erase(current)
				occupied[next] = i
				positions[i] = next
				paths[i].append(next)
				moves += 1
				moved = true
				if arrival[i] < 0 and data.can_traverse(next, data.player_spawn): arrival[i] = rounds
		if not moved:
			stopped = "no_progress"
			break
	var reached := 0
	var no_legal := 0
	var near_no_legal := 0
	var exact := ExactFlow.build(data, data.player_spawn)
	var distance_to_player: Array[int] = []
	for i in range(5):
		if data.can_traverse(positions[i], data.player_spawn): reached += 1
		var legal := 0
		for direction: Vector2i in DungeonData.CARDINALS:
			var next := positions[i] + direction
			if next != data.player_spawn and not occupied.has(next) and data.can_traverse(positions[i], next): legal += 1
		if legal == 0:
			no_legal += 1
			if int(exact.get(positions[i], 9999)) <= 2: near_no_legal += 1
		distance_to_player.append(int(exact.get(positions[i], -1)))
	for actor in actors: actor.free()
	return {"rounds": rounds, "stop": stopped, "adjacent": reached, "no_legal": no_legal, "near_no_legal": near_no_legal, "arrival_rounds": arrival, "distances": distance_to_player, "moves": moves, "pathfinding_ms": total_usec / 1000.0, "paths": paths}

func run() -> void:
	for seed_value in range(5492026, 5492036):
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon()
		assert(data != null and not data.used_fallback and data.enemy_spawns.size() == 5)
		var bfs := simulate(data, false)
		var local := simulate(data, true)
		print("PURSUIT ", JSON.stringify({"seed": seed_value, "bfs": bfs, "local": local}))
	print("PASS: ten generated floors, five enemies, BFS versus local flow")
	quit()
