extends SceneTree
const LocalFlow = preload("res://scripts/enemies/enemy_local_flow.gd")
const Flow = preload("res://scripts/enemies/enemy_flow_map.gd")

func _initialize() -> void:
	call_deferred("validate")

func validate() -> void:
	var data := DungeonData.new()
	for y in range(7):
		for x in range(9): data.set_tile(Vector2i(x, y), DungeonData.TileType.FLOOR)
	var flow = LocalFlow.new()
	var map: Dictionary = flow.get_distances(data, Vector2i(5, 3))
	assert(flow.full_builds == 1 and map[Vector2i(0, 3)] == 5)
	map = flow.get_distances(data, Vector2i(6, 3))
	assert(flow.full_builds == 1 and map[Vector2i(6, 3)] == 0 and map[Vector2i(5, 3)] == 1)
	assert(flow.last_local_refresh_cells == 30)
	assert(map[Vector2i(3,3)] == 3 and map[Vector2i(0,3)] == 5)
	for i in range(8): flow.get_distances(data, Vector2i(6, 3))
	assert(flow.full_builds == 1)
	map = flow.get_distances(data, Vector2i(6, 3))
	assert(flow.full_builds == 2 and map[Vector2i(0, 3)] == 6)
	data.remove_tile(Vector2i(3, 3))
	flow.get_distances(data, Vector2i(6, 3))
	assert(flow.full_builds == 3)
	var actor := Skeleton.new()
	actor.dungeon_data = data
	actor.grid_position = Vector2i(4, 3)
	map = flow.get_distances(data, Vector2i(6, 3))
	var occupied := {Vector2i(5, 3): true}
	var next := actor.local_flow_step(Vector2i(6, 3), occupied, map)
	assert(next != actor.grid_position and not occupied.has(next) and data.can_traverse(actor.grid_position, next))
	actor.movement_bounds = Rect2i(4, 3, 1, 1)
	assert(actor.local_flow_step(Vector2i(6, 3), occupied, map) == actor.grid_position)
	actor.free()
	var open := DungeonData.new()
	for y in range(12):
		for x in range(12): open.set_tile(Vector2i(x,y), DungeonData.TileType.FLOOR)
	for step in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i(1,1)]:
		var moving = LocalFlow.new()
		var initial := Vector2i(5,5)
		moving.get_distances(open,initial)
		var target: Vector2i = initial+step
		var updated: Dictionary = moving.get_distances(open,target)
		assert(moving.full_builds == 1)
		assert(moving.last_local_refresh_cells == (34 if step == Vector2i(1,1) else 30))
		var before := Rect2i(initial-Vector2i(2,2),Vector2i(5,5))
		var after := Rect2i(target-Vector2i(2,2),Vector2i(5,5))
		for y in range(2,9):
			for x in range(2,9):
				var tile := Vector2i(x,y)
				if before.has_point(tile) or after.has_point(tile):
					assert(updated[tile] == absi(x-target.x)+absi(y-target.y))
		moving.get_distances(open,target)
		assert(moving.last_local_refresh_cells == 0 and moving.full_builds == 1)
	# Detours outside the refresh union must receive a replacement distance.
	var wall := DungeonData.new()
	for y in range(9):
		for x in range(10):
			if x == 4 and y > 0: continue
			wall.set_tile(Vector2i(x,y),DungeonData.TileType.FLOOR)
	var wall_flow = LocalFlow.new()
	wall_flow.get_distances(wall,Vector2i(5,4))
	assert(wall_flow.distances.has(Vector2i(3,4)))
	var wall_map: Dictionary = wall_flow.get_distances(wall,Vector2i(6,4))
	assert(wall_map[Vector2i(3,4)] == 11 and wall_flow.full_builds == 1)
	assert(wall_flow.last_refresh_explored > 30)
	var wall_truth := Flow.build(wall,Vector2i(6,4))
	for tile in wall_truth:
		assert(wall_map.has(tile)) # No reachable tile may become unknown.
		if Rect2i(3,2,6,5).has_point(tile): assert(wall_map[tile] == wall_truth[tile])
	# An actually disconnected tile is not assigned a fabricated distance.
	wall.set_tile(Vector2i(40,40),DungeonData.TileType.FLOOR)
	wall_flow.get_distances(wall,Vector2i(6,4))
	var disconnected: Dictionary = wall_flow.get_distances(wall,Vector2i(5,4))
	assert(not disconnected.has(Vector2i(40,40)))
	# Concrete regression: the previously erased enemy tile remains usable
	# immediately on phase 12, without waiting for phase 21's full rebuild.
	TestDungeonFactory.rng.seed = 5492030
	var generated := TestDungeonFactory.create_configured_dungeon(load("res://config/standard_generation.tres"),1)
	var regression = LocalFlow.new()
	regression.get_distances(generated,Vector2i(6,5))
	var fixed: Dictionary = regression.get_distances(generated,Vector2i(6,4))
	assert(fixed[Vector2i(4,7)] == 7 and regression.full_builds == 1)
	var pursuer := Skeleton.new()
	pursuer.dungeon_data = generated
	pursuer.grid_position = Vector2i(4,7)
	pursuer.local_previous_tile = Vector2i(5,7)
	pursuer.local_has_previous = true
	assert(pursuer.local_flow_step(Vector2i(6,4),{},fixed) != pursuer.grid_position)
	pursuer.free()
	wall_flow.get_distances(wall,Vector2i(8,4))
	assert(wall_flow.full_builds == 3) # Topology reset plus the large target jump.
	print("PASS: targeted BFS across wall detours, 39-turn regression, 30/34 writes, distant caching, rebuilds and bounded movement")
	quit()
