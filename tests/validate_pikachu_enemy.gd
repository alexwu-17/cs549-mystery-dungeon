extends SceneTree
const Policy = preload("res://scripts/combat/pikachu_enemy_policy.gd")
const Helper = preload("res://tests/round_test_helper.gd")

func _initialize() -> void:
	call_deferred("validate")

func validate() -> void:
	var policy = Policy.new()
	var state := PokemonBattleState.new()
	state.reset(load("res://config/species/pikachu.tres"))
	var rng := RandomNumberGenerator.new()
	var reference := RandomNumberGenerator.new()
	rng.seed = 701
	reference.seed = 701
	var counts := [0, 0, 0, 0]
	for i in range(10000):
		var roll := reference.randi_range(0, 99)
		var slot: int = policy.choose_slot(state, rng, func(_move): return true)
		var expected := 1 if roll < 10 else (0 if roll < 40 else (-1 if roll < 70 else 2))
		assert(slot == expected and rng.state == reference.state)
		counts[0 if slot == 1 else (1 if slot == 0 else (2 if slot == -1 else 3))] += 1
	assert(counts.all(func(n): return n > 850))
	# Unavailable Electro Ball falls back without spending PP or attacking through blockers.
	var blocked_seed := seed_for(70, 99)
	rng.seed = blocked_seed
	assert(policy.choose_slot(state, rng, func(move): return move.move_id != &"electro_ball") == -1)
	state.remaining_pp[2] = 0
	rng.seed = blocked_seed
	assert(policy.choose_and_spend(state, rng, func(_move): return true) == null)
	var main = load("res://scenes/main/main.tscn").instantiate()
	main.use_elevation_test = true
	root.add_child(main)
	Helper.complete_introduction(main)
	var data := DungeonData.new()
	data.rooms = [Rect2i(0, 0, 5, 3)]
	for y in range(3):
		for x in range(5): data.set_tile(Vector2i(x, y), DungeonData.TileType.FLOOR)
	data.player_spawn = Vector2i(1, 1)
	main.dungeon = data
	assert(main.dungeon_renderer.render_dungeon(data, true))
	main.spawn_test_enemies()
	main.player.setup(data.player_spawn, data, main.dungeon_renderer)
	var enemy: Skeleton = main._spawn_regular_enemy(Vector2i(2, 1), load("res://scenes/enemies/pikachu.tscn"))
	main.refresh_fog()
	var hp: int = main.player.health.current
	var growl_pp: int = enemy.battle_state.remaining_pp[1]
	enemy.attack_rng.seed = seed_for(0, 9)
	main.run_enemy_turn()
	Helper.complete(main)
	assert(main.player.battle_state.get_stage(&"attack") == -1)
	assert(main.player.health.current == hp and enemy.battle_state.remaining_pp[1] == growl_pp - 1)
	assert(not main.resolving_turn and not enemy.attack_resolution_pending)
	main.player.battle_state.reset_stages()
	var ball_pp: int = enemy.battle_state.remaining_pp[2]
	enemy.attack_rng.seed = blocked_seed
	main.run_enemy_turn()
	Helper.complete(main)
	assert(main.player.health.current < hp and enemy.battle_state.remaining_pp[2] == ball_pp - 1)
	# With a wall blocking the lane, the same Electro Ball roll pursues without PP loss.
	main.enemy_occupancy.erase(enemy.grid_position)
	enemy.grid_position = Vector2i(4, 1)
	enemy.position = main.dungeon_renderer.get_entity_world_position(enemy.grid_position)
	main.enemy_occupancy[enemy.grid_position] = enemy
	data.set_tile(Vector2i(3, 1), DungeonData.TileType.VOID)
	ball_pp = enemy.battle_state.remaining_pp[2]
	hp = main.player.health.current
	enemy.attack_rng.seed = blocked_seed
	main.run_enemy_turn()
	Helper.complete(main)
	assert(enemy.grid_position != Vector2i(4, 1))
	assert(main.player.health.current == hp and enemy.battle_state.remaining_pp[2] == ball_pp)
	main.free()
	await process_frame
	print("PASS: Pikachu exact probability bands, unavailable/zero-PP fallback, Growl stage and Electro Ball damage")
	quit()

func seed_for(low: int, high: int) -> int:
	var rng := RandomNumberGenerator.new()
	for value in range(10000):
		rng.seed = value
		var roll := rng.randi_range(0, 99)
		if roll >= low and roll <= high: return value
	assert(false)
	return 0
