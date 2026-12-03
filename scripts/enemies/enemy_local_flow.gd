extends RefCounted
## Approximate flow field: refresh nearby and just-departed tiles, cache farther
## distances and rebuild periodically. Enemy movement remains a bounded search.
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
	var delta := target - goal
	if floor != data or revision != data.topology_revision or phases >= REBUILD_INTERVAL or maxi(absi(delta.x), absi(delta.y)) > 1:
		floor = data
		revision = data.topology_revision
		goal = target
		distances = Flow.build(data, target)
		phases = 1
		full_builds += 1
		return distances
	if target != goal:
		var old_bounds := Rect2i(goal - Vector2i(RADIUS, RADIUS), Vector2i(2 * RADIUS + 1, 2 * RADIUS + 1))
		goal = target
		var bounds := Rect2i(target - Vector2i(RADIUS, RADIUS), Vector2i(2 * RADIUS + 1, 2 * RADIUS + 1))
		_refresh_targets(data, target, bounds, old_bounds)
	phases += 1
	return distances

func _refresh_targets(data: DungeonData, target: Vector2i, bounds: Rect2i, old_bounds: Rect2i) -> void:
	var requested := {}
	var pending := {}
	var scan_bounds := bounds.merge(old_bounds)
	for y in range(scan_bounds.position.y, scan_bounds.end.y):
		for x in range(scan_bounds.position.x, scan_bounds.end.x):
			var tile := Vector2i(x,y)
			if not bounds.has_point(tile) and not old_bounds.has_point(tile): continue
			requested[tile] = true
			if data.is_walkable(tile): pending[tile] = true
	last_local_refresh_cells = requested.size()
	# Search may leave the refresh region to follow real routes around walls.
	# Only requested values are committed; farther cached values are untouched.
	var fresh := {target:0}
	var queue: Array[Vector2i] = [target]
	pending.erase(target)
	var index := 0
	while index < queue.size() and not pending.is_empty():
		var current := queue[index]
		index += 1
		for direction: Vector2i in DIRECTIONS:
			var next := current + direction
			if fresh.has(next) or not data.can_traverse(next,current): continue
			fresh[next] = int(fresh[current])+1
			pending.erase(next)
			queue.append(next)
	last_refresh_explored = fresh.size()
	for tile in requested:
		if fresh.has(tile): distances[tile] = fresh[tile]
		else: distances.erase(tile) # Search exhausted: genuinely unreachable/void.
