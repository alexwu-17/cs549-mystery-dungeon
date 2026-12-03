extends RefCounted
## Frozen original policy for offline comparisons only; never loaded by gameplay.
const Flow = preload("res://scripts/enemies/enemy_flow_map.gd")
const DIRECTIONS = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const RADIUS := 2
const REBUILD_INTERVAL := 10
var floor: DungeonData
var revision := -1
var goal := Vector2i.ZERO
var distances: Dictionary = {}
var phases := 0
var full_builds := 0
var last_local_refresh_cells := 0
var last_refresh_explored := 0

func get_distances(data: DungeonData, target: Vector2i) -> Dictionary:
	last_local_refresh_cells = 0
	last_refresh_explored = 0
	if floor != data or revision != data.topology_revision or phases >= REBUILD_INTERVAL:
		floor = data
		revision = data.topology_revision
		goal = target
		distances = Flow.build(data, target)
		phases = 1
		full_builds += 1
		return distances
	if target != goal:
		last_local_refresh_cells = 25
		goal = target
		var bounds := Rect2i(target - Vector2i(RADIUS, RADIUS), Vector2i(2 * RADIUS + 1, 2 * RADIUS + 1))
		for y in range(bounds.position.y, bounds.end.y):
			for x in range(bounds.position.x, bounds.end.x):
				distances.erase(Vector2i(x, y))
		var local := {target: 0}
		var queue: Array[Vector2i] = [target]
		var index := 0
		while index < queue.size():
			var current := queue[index]
			index += 1
			for direction: Vector2i in DIRECTIONS:
				var next := current + direction
				if not bounds.has_point(next) or local.has(next) or not data.can_traverse(next, current): continue
				local[next] = int(local[current]) + 1
				queue.append(next)
		last_refresh_explored = local.size()
		for tile in local: distances[tile] = local[tile]
	phases += 1
	return distances
