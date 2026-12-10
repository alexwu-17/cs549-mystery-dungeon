class_name TestDungeonFactory
extends RefCounted

const Router = preload("res://scripts/dungeon/corridor_router.gd")
const Quality = preload("res://scripts/dungeon/dungeon_layout_quality.gd")
const TileType = DungeonData.TileType
const CORRIDOR_VAL = DungeonData.CORRIDOR_VAL
const ROWS = 22
const COLS = 30
const MAX_LAYOUT_ATTEMPTS = 32

static var grid: Array[Array] = []
static var room_id_grid: Array[Array] = []
static var discovered: Array[Array] = []
static var rng = RandomNumberGenerator.new()
static var last_statistics: Dictionary = {}
static var last_quality_report: Dictionary = {}
static var last_quality_attempts: Array[Dictionary] = []
static var last_layout_quality: Dictionary = {}
static var _default_config: DungeonGenerationConfig
## Optional, read-only presentation observer. Ordinary generation leaves this unset.
static var generation_observer: Callable

static func _observe_generation(event: String, dungeon: DungeonData, extra: Dictionary = {}) -> void:
	if generation_observer.is_valid(): generation_observer.call(event, dungeon, extra)



static func get_default_config() -> DungeonGenerationConfig:
	# Load after script initialization. Preloading this scripted Resource can leave
	# it uninitialized under Godot 4.4.1's global-class dependency loading order.
	if _default_config == null:
		_default_config = load("res://config/standard_generation.tres")
	return _default_config


static func evaluate_quality(dungeon: DungeonData, config: DungeonGenerationConfig) -> Dictionary:
	var settings: DungeonQualitySettings = Quality.DEFAULT_SETTINGS if config == null or config.quality_settings == null else config.quality_settings
	if not settings.enabled: return {}
	return Quality.evaluate(dungeon.rooms, dungeon.room_elevations, settings)


static func record_quality_statistics() -> void:
	if last_quality_report.is_empty(): return
	last_statistics["quality"] = Quality.summary(last_quality_report)
	if not last_quality_report.errors.is_empty():
		push_warning("Layout quality evaluation skipped: " + "; ".join(last_quality_report.errors))


static func create_2D_array(rows: int, cols: int, value) -> Array[Array]:
	var result: Array[Array] = []
	for row in range(rows):
		var cells: Array = []
		cells.resize(cols)
		cells.fill(value)
		result.append(cells)
	return result


static func change_probability(same_connections: int) -> int:
	return mini(10 + 30 * same_connections, 100)


static func assign_heights(count: int, config: DungeonGenerationConfig = null) -> Array[int]:
	if count <= 0: return []
	if config == null: config = get_default_config()
	if config.elevation_mode == DungeonGenerationConfig.ElevationMode.TWO_LEVEL:
		var heights: Array[int] = [rng.randi_range(0, 1)]
		var unchanged := 0
		for index in range(1, count):
			var next := heights[-1]
			if rng.randi_range(0, 99) < change_probability(unchanged):
				next = 1 - next
				unchanged = 0
			else:
				unchanged += 1
			heights.append(next)
		# Short placement-exhausted layouts may not reach the guaranteed 100% roll.
		# Prefer variety without discarding layouts or consuming additional RNG.
		if config.prefer_both_elevations and count > 1 and heights.all(func(height: int) -> bool: return height == heights[0]):
			heights[-1] = 1 - heights[0]
		return heights
	# Preserve the original three-level assignment and random sequence exactly.
	var result: Array[int] = [0]
	var same := 0
	for index in range(1, count):
		var height := result[-1]
		if rng.randi_range(0, 99) < change_probability(same):
			if height == 1:
				height = 0
			elif height == -1:
				height = 0
			else:
				height = -1 if rng.randi_range(0, 1) == 0 else 1
			same = 0
		else:
			same += 1
		result.append(height)
	return result


static func create_configured_dungeon(config: DungeonGenerationConfig, floor_number: int = 1) -> DungeonData:
	var errors := config.validation_errors()
	if not errors.is_empty():
		push_error("Invalid dungeon generation configuration: " + "; ".join(errors))
		return null
	return create_test_dungeon(config.placement_attempts, config.map_size, config,floor_number)


static func create_test_dungeon(placement_attempts: int = -1, map_size: Vector2i = Vector2i.ZERO, config: DungeonGenerationConfig = null, floor_number: int = 1) -> DungeonData:
	if config == null: config = get_default_config()
	if placement_attempts < 0: placement_attempts = config.placement_attempts
	if map_size == Vector2i.ZERO: map_size = config.map_size
	var errors := config.validation_errors()
	if not errors.is_empty():
		push_error("Invalid dungeon generation configuration: " + "; ".join(errors))
		return null
	last_quality_report = {}
	last_quality_attempts = []
	var routing_attempts := 0
	var limit := config.layout_attempts
	var skeletons := 7 if floor_number in [3,4] else config.skeleton_limit
	var distinct_rooms := 5 if floor_number in [3,4] else 4
	for attempt in range(limit):
		var dungeon := try_layout(placement_attempts, map_size, config)
		if not last_layout_quality.is_empty():
			last_layout_quality["attempt"] = attempt + 1
			last_layout_quality["outcome"] = "routing_failed" if dungeon.connections.is_empty() else "validation_failed"
			last_quality_attempts.append(last_layout_quality)
		routing_attempts += dungeon.routing_attempts
		if not dungeon.connections.is_empty() and validate_floor(dungeon):
			dungeon.generation_attempts = attempt + 1
			dungeon.routing_attempts = routing_attempts
			finish_spawns(dungeon, map_size, skeletons,distinct_rooms)
			_observe_generation("accepted", dungeon, {"attempt": attempt + 1})
			last_statistics = {"layouts": attempt + 1, "routes": routing_attempts, "fallback": false, "size": map_size}
			last_quality_report = last_layout_quality
			if not last_quality_report.is_empty(): last_quality_report["outcome"] = "accepted"
			record_quality_statistics()
			return dungeon
		_observe_generation("rejected_layout", dungeon, {"attempt": attempt + 1})
	push_warning("Elevation generation exhausted %d layouts at %s; using known-valid elevated fallback." % [limit, map_size])
	push_warning("Generation fallback uses two 4x4 rooms and an east-uphill ramp, irrespective of requested room counts/dimensions.")
	var fallback := create_fallback_dungeon()
	fallback.map_bounds = Rect2i(Vector2i.ZERO, map_size)
	fallback.generation_attempts = limit
	fallback.routing_attempts = routing_attempts
	finish_spawns(fallback, map_size, skeletons,distinct_rooms)
	last_statistics = {"layouts": limit, "routes": routing_attempts, "fallback": true, "size": map_size}
	last_quality_report = evaluate_quality(fallback, config)
	if not last_quality_report.is_empty(): last_quality_report["outcome"] = "fallback"
	record_quality_statistics()
	return fallback


static func try_layout(placement_attempts: int, size: Vector2i, config: DungeonGenerationConfig = null) -> DungeonData:
	if config == null: config = get_default_config()
	last_layout_quality = {}
	var dungeon := DungeonData.new()
	var desired_rooms := rng.randi_range(5 if config == null else config.minimum_rooms, 7 if config == null else config.maximum_rooms)
	dungeon.map_bounds = Rect2i(Vector2i.ZERO, size)
	_observe_generation("layout_start", dungeon, {"desired": desired_rooms})
	for attempt in range(placement_attempts):
		var w := rng.randi_range(4 if config == null else config.minimum_room_size.x, 7 if config == null else config.maximum_room_size.x)
		var h := rng.randi_range(4 if config == null else config.minimum_room_size.y, 6 if config == null else config.maximum_room_size.y)
		var room := Rect2i(rng.randi_range(1, size.x - w - 2), rng.randi_range(1, size.y - h - 2), w, h)
		if not dungeon.rooms.any(func(other: Rect2i) -> bool: return other.grow(1).intersects(room)):
			dungeon.rooms.append(room)
			_observe_generation("room_accepted", dungeon, {"candidate": room, "attempt": attempt + 1})
		else:
			_observe_generation("room_rejected", dungeon, {"candidate": room, "attempt": attempt + 1})
		if dungeon.rooms.size() >= desired_rooms:
			break
	if dungeon.rooms.size() < 2:
		return dungeon
	if config != null and config.require_minimum_rooms and dungeon.rooms.size() < config.minimum_rooms:
		return dungeon
	dungeon.room_elevations = assign_heights(dungeon.rooms.size(), config)
	_observe_generation("elevations", dungeon)
	last_layout_quality = evaluate_quality(dungeon, config)
	if not last_layout_quality.is_empty(): last_layout_quality["stage"] = "before_rasterization"
	for id in range(dungeon.rooms.size()):
		var room := dungeon.rooms[id]
		for y in range(room.position.y, room.end.y):
			for x in range(room.position.x, room.end.x):
				dungeon.set_tile(Vector2i(x, y), TileType.FLOOR, dungeon.room_elevations[id])
	dungeon.player_spawn = dungeon.rooms[0].get_center()
	_observe_generation("rooms_carved", dungeon)
	for id in range(1, dungeon.rooms.size()):
		var a := dungeon.rooms[id - 1].get_center()
		var b := dungeon.rooms[id].get_center()
		var ha := dungeon.room_elevations[id - 1]
		var hb := dungeon.room_elevations[id]
		var success: bool
		if ha == hb:
			success = Router.flat_connection(a, b, ha, dungeon, size, rng.randi_range(0, 1) == 0)
		else:
			var forbidden := Vector2i.DOWN if config.restrict_camera_hidden_ramps else Vector2i.ZERO
			success = Router.elevated_connection(a if ha < hb else b, b if ha < hb else a, mini(ha, hb), dungeon, size, rng, forbidden) >= 0
		if not success:
			_observe_generation("connection_failed", dungeon, {"from": id - 1, "to": id})
			dungeon.connections.clear()
			return dungeon
		dungeon.connections.append(Vector2i(id - 1, id))
		_observe_generation("connection", dungeon, {"from": id - 1, "to": id})
	return dungeon


static func validate_floor(dungeon: DungeonData) -> bool:
	if dungeon.rooms.is_empty() or dungeon.rooms.size() != dungeon.room_elevations.size():
		return false
	for id in range(dungeon.rooms.size()):
		if dungeon.room_elevations[id] not in [-1, 0, 1]:
			return false
		var room := dungeon.rooms[id]
		for y in range(room.position.y, room.end.y):
			for x in range(room.position.x, room.end.x):
				if dungeon.get_elevation(Vector2i(x, y)) != dungeon.room_elevations[id]:
					return false
	var reachable := reachable_tiles(dungeon)
	for tile: Vector2i in dungeon.tiles:
		if dungeon.is_walkable(tile) and not reachable.has(tile):
			return false
		for direction: Vector2i in DungeonData.CARDINALS:
			if dungeon.is_walkable(tile + direction) and not dungeon.can_traverse(tile, tile + direction):
				return false
	for segment in dungeon.ramp_segments:
		for index in range(5):
			var tile: Vector2i = segment.lower_buffer + segment.direction * index
			for room in dungeon.rooms:
				if room.has_point(tile):
					return false
	# Reject layouts with no legal staircase site before finalizing spawns.
	return not staircase_candidates(dungeon, reachable).is_empty()


static func finish_spawns(dungeon: DungeonData, size: Vector2i, skeleton_limit: int = 3, distinct_room_limit: int = 4) -> void:
	grid = create_2D_array(size.y, size.x, TileType.VOID)
	room_id_grid = create_2D_array(size.y, size.x, -2)
	discovered = create_2D_array(size.y, size.x, false)
	for tile: Vector2i in dungeon.tiles:
		grid[tile.y][tile.x] = dungeon.get_tile(tile)
		room_id_grid[tile.y][tile.x] = CORRIDOR_VAL
	for id in range(dungeon.rooms.size()):
		var room := dungeon.rooms[id]
		for y in range(room.position.y, room.end.y):
			for x in range(room.position.x, room.end.x):
				room_id_grid[y][x] = id
	place_spawns(dungeon, reachable_tiles(dungeon), skeleton_limit,distinct_room_limit)
	grid[dungeon.stairs_position.y][dungeon.stairs_position.x] = TileType.STAIRS


static func create_fallback_dungeon() -> DungeonData:
	# Two flat rooms separated by exactly one reserved three-tile slope.
	var dungeon := DungeonData.new()
	dungeon.used_fallback = true
	dungeon.rooms = [Rect2i(2, 2, 4, 4), Rect2i(11, 2, 4, 4)]
	dungeon.room_elevations = [0, 1]
	dungeon.connections = [Vector2i(0, 1)]
	for id in range(2):
		var room := dungeon.rooms[id]
		for y in range(room.position.y, room.end.y):
			for x in range(room.position.x, room.end.x):
				dungeon.set_tile(Vector2i(x, y), TileType.FLOOR, id)
	dungeon.add_ramp(Vector2i(6, 3), Vector2i.RIGHT, 0)
	dungeon.player_spawn = Vector2i(3, 3)
	return dungeon


static func reachable_tiles(dungeon: DungeonData) -> Dictionary:
	var visited: Dictionary = {}
	if not dungeon.is_walkable(dungeon.player_spawn):
		return visited
	var queue: Array[Vector2i] = [dungeon.player_spawn]
	visited[dungeon.player_spawn] = 0
	var index := 0
	while index < queue.size():
		var position := queue[index]
		index += 1
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbor := position + direction
			if dungeon.can_traverse(position, neighbor) and not visited.has(neighbor):
				visited[neighbor] = visited[position] + 1
				queue.append(neighbor)
	return visited


static func place_spawns(dungeon: DungeonData, reachable: Dictionary, skeleton_limit: int = 3, distinct_room_limit: int = 4) -> void:
	# Any reachable room tile is eligible, including the starting room.
	# Keep the standardized ramp and its buffers intact.
	var stair_candidates := staircase_candidates(dungeon, reachable)
	var stairs := stair_candidates[rng.randi_range(0, stair_candidates.size() - 1)]
	dungeon.stairs_position = stairs
	dungeon.set_tile(stairs, TileType.STAIRS, dungeon.get_elevation(stairs))
	var candidates: Array[Vector2i] = []
	for position: Vector2i in reachable:
		if position != dungeon.player_spawn and position != stairs and room_id_grid[position.y][position.x] >= 0:
			candidates.append(position)
	if skeleton_limit > candidates.size():
		push_warning("Requested %d skeletons; only %d unique room spawn tiles are available." % [skeleton_limit, candidates.size()])
	# Spread the requested leading enemies across distinct rooms, then allow random
	# room tiles for the remainder. Small/fallback layouts use all eligible rooms.
	var room_candidates: Dictionary = {}
	for position in candidates:
		var room_id := dungeon.get_room_id(position)
		if not room_candidates.has(room_id): room_candidates[room_id] = []
		room_candidates[room_id].append(position)
	var available_rooms := room_candidates.keys()
	var distinct_count := mini(mini(distinct_room_limit, skeleton_limit), available_rooms.size())
	for i in range(distinct_count):
		var room_choice := rng.randi_range(0, available_rooms.size() - 1)
		var tiles: Array = room_candidates[available_rooms[room_choice]]
		var position: Vector2i = tiles[rng.randi_range(0, tiles.size() - 1)]
		dungeon.enemy_spawns.append(position)
		candidates.erase(position)
		available_rooms.remove_at(room_choice)
	for i in range(mini(skeleton_limit - distinct_count, candidates.size())):
		var choice := rng.randi_range(0, candidates.size() - 1)
		dungeon.enemy_spawns.append(candidates[choice])
		candidates.remove_at(choice)


static func staircase_candidates(dungeon: DungeonData, reachable: Dictionary) -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	for position: Vector2i in reachable:
		if position == dungeon.player_spawn or dungeon.get_room_id(position) < 0 or dungeon.reserved_transitions.has(position) or dungeon.get_tile(position) == TileType.RAMP:
			continue
		var near_corridor := false
		for y in range(-1, 2):
			for x in range(-1, 2):
				if dungeon.get_tile(position + Vector2i(x, y)) == TileType.CORRIDOR:
					near_corridor = true
		if not near_corridor:
			candidates.append(position)
	return candidates


static func create_elevation_test_dungeon() -> DungeonData:
	var dungeon := DungeonData.new()
	dungeon.legacy_ramp = true
	dungeon.rooms = [Rect2i(0, 0, 5, 5), Rect2i(8, 0, 5, 5)]
	dungeon.room_elevations = [0, 1]
	for x in range(0, 5):
		for y in range(0, 5):
			dungeon.set_tile(Vector2i(x, y), TileType.FLOOR, 0)
	for x in range(5, 7):
		dungeon.set_tile(Vector2i(x, 2), TileType.CORRIDOR, 0)
	dungeon.set_tile(Vector2i(7, 2), TileType.RAMP, 0)
	for x in range(8, 13):
		for y in range(0, 5):
			dungeon.set_tile(Vector2i(x, y), TileType.FLOOR, 1)
	dungeon.player_spawn = Vector2i(2, 2)
	dungeon.enemy_spawns = [Vector2i(10, 2)]
	dungeon.stairs_position = Vector2i(11, 3)
	dungeon.set_tile(dungeon.stairs_position, TileType.STAIRS, 1)
	return dungeon
