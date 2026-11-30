extends SceneTree
const Flow = preload("res://scripts/enemies/enemy_flow_map.gd")

func _initialize() -> void:
	call_deferred("validate")

func validate() -> void:
	var data := DungeonData.new()
	for x in range(23):
		for y in range(3): data.set_tile(Vector2i(x, y), DungeonData.TileType.FLOOR, 0)
	var goal := Vector2i(0, 1)
	var distances: Dictionary = Flow.build(data, goal)
	var enemy: Skeleton = load("res://scenes/enemies/test_enemy.tscn").instantiate()
	root.add_child(enemy)
	enemy.dungeon_data = data
	enemy.grid_position = Vector2i(16, 1)
	var preferred := Vector2i(15, 1)
	enemy.movement_rng.seed = 8721
	var chosen := 0
	for i in range(10000):
		var next := enemy.distant_step(preferred, goal, {}, distances)
		if next == preferred: chosen += 1
		else:
			assert(next in [Vector2i(17, 1), Vector2i(16, 0), Vector2i(16, 2)])
	assert(chosen > 1850 and chosen < 2150)
	print("PREFERRED ", chosen, "/10000")
	# Threshold is measured at the preferred tile; no random draw below 15.
	enemy.grid_position = Vector2i(15, 1)
	var before := enemy.movement_rng.state
	assert(enemy.distant_step(Vector2i(14, 1), goal, {}, distances) == Vector2i(14, 1))
	assert(enemy.movement_rng.state == before)
	# The nonpreferred branch respects occupancy and boundaries, and waits in a dead end.
	enemy.grid_position = Vector2i(16, 1)
	var seed := 0
	var rng := RandomNumberGenerator.new()
	while true:
		rng.seed = seed
		if rng.randf() >= 0.2: break
		seed += 1
	enemy.movement_rng.seed = seed
	var blocked := {Vector2i(17, 1): true, Vector2i(16, 0): true}
	assert(enemy.distant_step(preferred, goal, blocked, distances) == Vector2i(16, 2))
	enemy.movement_rng.seed = seed
	blocked[Vector2i(16, 2)] = true
	assert(enemy.distant_step(preferred, goal, blocked, distances) == enemy.grid_position)
	# Exercise the normal movement entry point, not just the selector.
	var renderer := DungeonRenderer.new()
	renderer.dungeon_data = data
	root.add_child(renderer)
	enemy.dungeon_renderer = renderer
	enemy.reset_battle_state()
	enemy.attack_policy = null
	enemy.grid_position = Vector2i(16, 1)
	enemy.movement_rng.seed = seed
	enemy.take_turn(goal, {Vector2i(17, 1): true, Vector2i(16, 0): true}, Callable(), distances, true)
	assert(enemy.grid_position == Vector2i(16, 2))
	enemy.free()
	renderer.free()
	print("PASS: distant pursuit threshold, 20 percent preferred, legal alternatives and dead-end wait")
	quit()
