extends SceneTree
## Deterministic grid-level experiment; see docs/moving_combat_pursuit.md.
const LocalFlow = preload("res://tests/fixtures/pathfinding/original_local_flow.gd")
const Species = preload("res://config/species/chimchar.tres")
const EnemySpecies = preload("res://config/species/stunky.tres")
const Ember = preload("res://config/moves/ember.tres")
const Scratch = preload("res://config/moves/scratch.tres")
const LIMIT := 400

func _initialize() -> void:
	call_deferred("run")

func simulate(data: DungeonData, local: bool) -> Dictionary:
	var positions: Array[Vector2i] = data.enemy_spawns.duplicate()
	var occupied := {}
	var alive: Array[bool] = []
	var actors: Array[Skeleton] = []
	var health: Array[PokemonBattleState] = []
	var arrival: Array[int] = []
	var defeat: Array[int] = []
	for i in range(5):
		occupied[positions[i]] = i
		alive.append(true)
		var enemy := Skeleton.new()
		enemy.dungeon_data = data
		actors.append(enemy)
		var state := PokemonBattleState.new()
		state.reset(EnemySpecies)
		health.append(state)
		arrival.append(0 if data.can_traverse(positions[i], data.player_spawn) else -1)
		defeat.append(-1)
	var player := data.player_spawn
	var player_state := PokemonBattleState.new()
	player_state.reset(Species)
	var ember_pp: int = Ember.maximum_pp
	var scratch_pp: int = Scratch.maximum_pp
	var visits := {player: 1}
	var rng := RandomNumberGenerator.new()
	rng.seed = 82731
	var route_rng := RandomNumberGenerator.new()
	route_rng.seed = 9173
	var flow = LocalFlow.new()
	var target := -1
	var total_usec := 0
	var player_moves := 0
	var attacks := {"ember": 0, "scratch": 0, "basic": 0}
	var enemy_attacks := 0
	var incoming_damage := 0
	var rounds := 0
	var completed := false
	for turn in range(1, LIMIT + 1):
		rounds = turn
		# Maintain a target while adjacent; otherwise pick the lowest index.
		if target < 0 or not alive[target] or not data.can_traverse(player, positions[target]):
			target = -1
			for i in range(5):
				if alive[i] and data.can_traverse(player, positions[i]):
					target = i
					break
		if target >= 0:
			if arrival[target] < 0: arrival[target] = turn - 1
			var amount: int
			if ember_pp > 0:
				ember_pp -= 1
				attacks.ember += 1
				amount = PokemonDamage.move_damage(player_state, health[target], Ember)
			elif scratch_pp > 0:
				scratch_pp -= 1
				attacks.scratch += 1
				amount = PokemonDamage.move_damage(player_state, health[target], Scratch)
			else:
				attacks.basic += 1
				amount = PokemonDamage.basic_damage(player_state, health[target])
			health[target].health.damage(amount)
			if health[target].health.current == 0:
				alive[target] = false
				defeat[target] = turn
				occupied.erase(positions[target])
				target = -1
		else:
			# Explore least-visited legal adjacent tiles; deterministic seed breaks ties.
			var directions: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
			var rotation := route_rng.randi_range(0, 3)
			var best := player
			var fewest := 2147483647
			for offset in range(4):
				var candidate := player + directions[(rotation + offset) % 4]
				if occupied.has(candidate) or candidate == data.stairs_position or not data.can_traverse(player, candidate): continue
				var seen: int = visits.get(candidate, 0)
				if seen < fewest:
					fewest = seen
					best = candidate
			if best != player:
				player = best
				player_moves += 1
				visits[player] = int(visits.get(player, 0)) + 1
		if occupied.is_empty():
			completed = true
			break
		var started := Time.get_ticks_usec()
		var distances: Dictionary = flow.get_distances(data, player) if local else {}
		total_usec += Time.get_ticks_usec() - started
		var order := range(5)
		for i in range(4, 0, -1):
			var j := rng.randi_range(0, i)
			var temp = order[i]
			order[i] = order[j]
			order[j] = temp
		for i in order:
			if not alive[i]: continue
			var current := positions[i]
			if data.can_traverse(current, player):
				if arrival[i] < 0: arrival[i] = turn
				enemy_attacks += 1
				incoming_damage += PokemonDamage.move_damage(health[i], player_state, Scratch)
				continue
			actors[i].grid_position = current
			started = Time.get_ticks_usec()
			var next: Vector2i = actors[i].local_flow_step(player, occupied, distances) if local else actors[i].next_step_toward(player, occupied)
			total_usec += Time.get_ticks_usec() - started
			assert(next == current or (data.can_traverse(current, next) and next != player and not occupied.has(next)))
			if next != current:
				actors[i].local_previous_tile = current
				actors[i].local_has_previous = true
				occupied.erase(current)
				occupied[next] = i
				positions[i] = next
				if arrival[i] < 0 and data.can_traverse(next, player): arrival[i] = turn
	for enemy in actors: enemy.free()
	return {"completed": completed, "turns": rounds, "player_moves": player_moves, "arrival_turns": arrival, "defeat_turns": defeat, "attacks": attacks, "enemy_attacks": enemy_attacks, "incoming_damage": incoming_damage, "pathfinding_ms": total_usec / 1000.0, "full_flow_builds": flow.full_builds}

func run() -> void:
	for seed_value in range(5492026, 5492036):
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon()
		assert(data != null and not data.used_fallback and data.enemy_spawns.size() == 5)
		print("MOVING_COMBAT ", JSON.stringify({"seed": seed_value, "bfs": simulate(data, false), "local": simulate(data, true)}))
	print("PASS: moving-player five-enemy combat pursuit comparison")
	quit()
