extends RefCounted
## Reuses terrain distances only while the floor, topology and goal match.
const Flow = preload("res://scripts/enemies/enemy_flow_map.gd")
var floor: DungeonData
var goal: Vector2i
var revision: int = -1
var distances: Dictionary = {}
var build_count: int = 0

func get_distances(data: DungeonData, target: Vector2i) -> Dictionary:
	if floor != data or revision != data.topology_revision or goal != target:
		floor = data
		goal = target
		revision = data.topology_revision
		distances = Flow.build(data, target)
		build_count += 1
	return distances

func clear() -> void:
	floor = null
	revision = -1
	distances = {}
