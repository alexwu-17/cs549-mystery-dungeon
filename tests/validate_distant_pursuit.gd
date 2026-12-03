extends SceneTree
const Flow = preload("res://scripts/enemies/enemy_flow_map.gd")
func _initialize() -> void: call_deferred("validate")
func validate() -> void:
	var data := DungeonData.new()
	for x in range(55):
		for y in range(3): data.set_tile(Vector2i(x,y),DungeonData.TileType.FLOOR,0)
	var goal := Vector2i(0,1)
	var distances: Dictionary = Flow.build(data,goal)
	var enemy: Skeleton = load("res://scenes/enemies/test_enemy.tscn").instantiate()
	root.add_child(enemy)
	enemy.dungeon_data = data
	for distance in [26,39,40,50]:
		enemy.grid_position = Vector2i(distance,1)
		var preferred := Vector2i(distance-1,1)
		enemy.movement_rng.seed = 8721
		var chosen := 0
		for trial in range(10000):
			var next := enemy.distant_step(preferred,goal,{},distances,3)
			if next == preferred: chosen += 1
			else: assert(next in [Vector2i(distance+1,1),Vector2i(distance,0),Vector2i(distance,2)])
		var expected := 2000 if distance >= 40 else 6000
		assert(absi(chosen-expected) < 200)
		print("PREFERRED distance=",distance," ",chosen,"/10000")
	for distance in [1,24,25,26,39,40,50]:
		enemy.grid_position = Vector2i(distance,1)
		var preferred := Vector2i(distance-1,1)
		var before := enemy.movement_rng.state
		for count in [1,2]:
			assert(enemy.distant_step(preferred,goal,{},distances,count) == preferred)
			assert(enemy.movement_rng.state == before)
		if distance <= 25:
			assert(enemy.distant_step(preferred,goal,{},distances,7) == preferred)
			assert(enemy.movement_rng.state == before)
	# Missing flow data retains the normal pathfinder result without a random roll.
	enemy.grid_position = Vector2i(40,1)
	var preferred := Vector2i(39,1)
	var before := enemy.movement_rng.state
	assert(enemy.distant_step(preferred,goal,{},{},7) == preferred and enemy.movement_rng.state == before)
	# Blockers and dead-end waiting remain enforced on the non-optimal branch.
	var seed := 0
	var rng := RandomNumberGenerator.new()
	while true:
		rng.seed = seed
		if rng.randf() >= 0.2: break
		seed += 1
	var blocked := {Vector2i(41,1):true,Vector2i(40,0):true}
	enemy.movement_rng.seed = seed
	assert(enemy.distant_step(preferred,goal,blocked,distances,3) == Vector2i(40,2))
	enemy.movement_rng.seed = seed
	blocked[Vector2i(40,2)] = true
	assert(enemy.distant_step(preferred,goal,blocked,distances,3) == enemy.grid_position)
	var renderer := DungeonRenderer.new()
	renderer.dungeon_data = data
	root.add_child(renderer)
	enemy.dungeon_renderer = renderer
	enemy.reset_battle_state()
	enemy.attack_policy = null
	enemy.movement_rng.seed = seed
	enemy.take_turn(goal,{Vector2i(41,1):true,Vector2i(40,0):true},Callable(),distances,true,3)
	assert(enemy.grid_position == Vector2i(40,2))
	# Two remaining actors still use the exact route with absent/stale flow data.
	enemy.grid_position = Vector2i(40,1)
	before = enemy.movement_rng.state
	enemy.take_turn(goal,{Vector2i(40,1):enemy},Callable(),{},true,2)
	assert(enemy.grid_position == preferred and enemy.movement_rng.state == before)
	enemy.free()
	renderer.free()
	print("PASS: 25/26/39/40 distance boundaries, 60/20 percent optimal, one/two-enemy exact path, blockers and movement entry point")
	quit()
