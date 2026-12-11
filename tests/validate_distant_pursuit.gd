extends SceneTree
const Flow = preload("res://scripts/enemies/enemy_flow_map.gd")
func _initialize() -> void: call_deferred("validate")
func validate() -> void:
	var data := DungeonData.new()
	for x in range(85):
		for y in range(3): data.set_tile(Vector2i(x,y),DungeonData.TileType.FLOOR,0)
	var goal := Vector2i(0,1)
	var distances: Dictionary = Flow.build(data,goal)
	var enemy: Skeleton = load("res://scenes/enemies/test_enemy.tscn").instantiate()
	root.add_child(enemy)
	enemy.dungeon_data = data
	for distance in [25,39,40,49,50,59,60,80]:
		enemy.grid_position = Vector2i(distance,1)
		var preferred := Vector2i(distance-1,1)
		enemy.movement_rng.seed = 8721
		var chosen := 0
		for trial in range(10000):
			var next := enemy.distant_step(preferred,goal,{},distances,3)
			if next == preferred: chosen += 1
			elif distance < 40: assert(next == enemy.grid_position)
			else: assert(next in [Vector2i(distance+1,1),Vector2i(distance,0),Vector2i(distance,2)])
		var expected := 8000 if distance < 40 else (7000 if distance < 50 else (6000 if distance < 60 else 5000))
		assert(absi(chosen-expected) < 200)
		print("PREFERRED distance=",distance," ",chosen,"/10000")
	for distance in [1,24,25,26,39,40,49,50,59,60,80]:
		enemy.grid_position = Vector2i(distance,1)
		var preferred := Vector2i(distance-1,1)
		var before := enemy.movement_rng.state
		for count in [1,2]:
			assert(enemy.distant_step(preferred,goal,{},distances,count) == preferred)
			assert(enemy.movement_rng.state == before)
		assert(enemy.distant_step(preferred,goal,{},distances,7,true) == preferred)
		assert(enemy.movement_rng.state == before)
		if distance < 25:
			assert(enemy.distant_step(preferred,goal,{},distances,7) == preferred)
			assert(enemy.movement_rng.state == before)
	# Near-range failure consumes only its probability roll, never an alternative draw.
	enemy.grid_position = Vector2i(39,1)
	var wait_seed := 0
	var wait_rng := RandomNumberGenerator.new()
	while true:
		wait_rng.seed = wait_seed
		if wait_rng.randf() >= 0.8: break
		wait_seed += 1
	enemy.movement_rng.seed = wait_seed
	assert(enemy.distant_step(Vector2i(38,1),goal,{},distances,4) == enemy.grid_position)
	assert(enemy.movement_rng.state == wait_rng.state)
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
		if rng.randf() >= 0.8: break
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
	enemy.grid_position = Vector2i(39,1)
	enemy.movement_rng.seed = wait_seed
	enemy.take_turn(goal,{},Callable(),distances,4)
	assert(enemy.grid_position == Vector2i(39,1) and enemy.movement_rng.state == wait_rng.state)
	enemy.grid_position = Vector2i(40,1)
	enemy.movement_rng.seed = seed
	enemy.take_turn(goal,{Vector2i(41,1):true,Vector2i(40,0):true},Callable(),distances,3)
	assert(enemy.grid_position == Vector2i(40,2))
	# Two remaining actors still use the exact route with absent/stale flow data.
	enemy.grid_position = Vector2i(40,1)
	before = enemy.movement_rng.state
	enemy.take_turn(goal,{Vector2i(40,1):enemy},Callable(),{},2)
	assert(enemy.grid_position == preferred and enemy.movement_rng.state == before)
	# Guaranteed phase passes through the real movement entry point without rolling.
	enemy.grid_position = Vector2i(60,1)
	before = enemy.movement_rng.state
	enemy.take_turn(goal,{},Callable(),distances,4,true)
	assert(enemy.grid_position == Vector2i(59,1) and enemy.movement_rng.state == before)
	# A stationary healing target must draw sustained progress from four distant enemies.
	var actors: Array[Skeleton] = []
	var occupied := {}
	for i in range(4):
		var actor := Skeleton.new()
		actor.dungeon_data = data
		actor.grid_position = Vector2i(65 + i * 4,1)
		actor.movement_rng.seed = 549 + i
		actors.append(actor)
		occupied[actor.grid_position] = true
	var contact_phase := 0
	for phase in range(1,161):
		for actor in actors:
			occupied.erase(actor.grid_position)
			var step := actor.local_flow_step(goal,occupied,distances)
			step = actor.distant_step(step,goal,occupied,distances,4,phase % 2 == 0)
			if step != actor.grid_position and step != goal:
				actor.local_previous_tile = actor.grid_position
				actor.local_has_previous = true
				actor.grid_position = step
			occupied[actor.grid_position] = true
			if data.can_traverse(actor.grid_position,goal): contact_phase = phase
		if contact_phase > 0: break
	assert(contact_phase > 0, "Four distant enemies failed to reach a stationary healing target")
	print("STATIONARY four-enemy contact phase=",contact_phase)
	for actor in actors: actor.free()
	enemy.free()
	renderer.free()
	print("PASS: all five distance bands, 80/70/60/50 percent pursuit, failed rolls below 40 wait, guaranteed phases preserve RNG, last-two exact paths, blockers and movement entry point")
	quit()
