extends SceneTree
const LocalFlow = preload("res://scripts/enemies/enemy_local_flow.gd")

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
	print("PASS: local flow refresh, periodic and topology rebuilds, bounded detour and room boundary")
	quit()
