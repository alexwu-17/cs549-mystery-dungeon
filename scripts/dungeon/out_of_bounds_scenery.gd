class_name OutOfBoundsScenery
extends Node3D
## Continuous procedural terrain around the logical map. The map sits on a
## plateau: at its west, north and east edges the ground drops into a lowland of
## small ridged mountains whose tops stay near map level, so the fixed gameplay
## camera (which only reaches a few tiles past the edge) looks down onto whole
## mountains. The flat border ground, apron and out-of-map filler on those sides
## are omitted by the renderer while this node owns them. Rendering only: no tiles,
## elevations, spawns, traversal or generator RNG change; noise is seeded from
## the renderer's visual seed plus the floor's spawn and stairs positions (read
## only), so each floor gets its own range. Built once per floor as spatial chunks.
##
## The terrain covers the west, north and east sides. Nothing rises south of the
## map, where the fixed camera sits; heights fade to the ground toward that line.

const SHADER = preload("res://shaders/out_of_bounds_terrain.gdshader")
## Vertex spacing in world units (one tile is 1.0); fine enough for small ridges.
const SPACING := 0.25
## Chunk size in world units, so off-screen parts are frustum-culled.
const CHUNK_SIZE := 16.0
## Where the terrain meets the remaining south border rocks it stays this far above them.
const CLEARANCE := 0.02
## How much the ridged layer shapes the mountains versus the rolling layer.
const RIDGE_BLEND := 0.6
## How far the strip tucked under the edge rock drops below the rim.
const TUCK_DROP := 1.5
## The terrain edge sits this far below the edge-rock tops.
const RIM_SINK := 0.06
const PEAK_SHARPNESS := 1.4

# Per query-cell lists of nearby half-tile segments. Height samples vastly
# outnumber edges; avoid rebuilding the same nine-cell search for each sample.
var _lower_edge_index: Dictionary = {}
var _cliff_edge_index: Dictionary = {}
var _stair_edge_index: Dictionary = {}

var material: ShaderMaterial
var chunks: Array[MeshInstance3D] = []
var diagnostics := {"vertices": 0, "triangles": 0, "mesh_nodes": 0, "max_height": 0.0}
var shade_lift: float = 0.0
var region: Rect2 # World-space XZ extent of the terrain grid.
var map_rect: Rect2 # World-space XZ edge of the logical map.
var kept: Dictionary = {} # Map cells the layout keeps as cave rock; no terrain over them.
var _open_field := false
var field_shoulder_height: float = 0.0
var cliff_base_edges: Array = []
var stair_base_edges: Array = []
var _stair_edge_lookup: Dictionary = {}
var winter_stair_drifts := false
var winter_cliff_drifts := false
var summer_cliff_banks := false
var _cliff_edge_lookup: Dictionary = {}
var cliff_growth_sites: Array = []
var _walkable_tiles: Dictionary = {}
var _lower_tiles: Dictionary = {}
var _lower_edges: Dictionary = {}
var _foliage_distance := PackedFloat32Array()
var _distance := PackedFloat32Array() # Per cell: distance from its centre to the nearest kept cell centre.
var _distance_origin := Vector2i.ZERO
var _distance_size := Vector2i.ZERO
var _quad_drawn := PackedByteArray() # Per grid quad: 1 when it is part of the terrain surface.
var south_cut: float = 0.0 # No terrain beyond this Z (south of the map).
var ground_level: float = 0.0
var _shade := Color.WHITE
var _columns: int = 0
var _rows: int = 0
var _heights := PackedFloat32Array()
var _surface_heights := PackedFloat32Array() # Before the tuck drop; normals use these.
var _floor_corners: Dictionary = {}
var _rolling := FastNoiseLite.new()
var _ridged := FastNoiseLite.new()
var _settings: Dictionary = {}
var shadows: bool = true
var background_build: RefCounted


func setup(data: DungeonData, backdrop: CaveTerrainBackdrop, renderer: DungeonRenderer) -> void:
	background_build = renderer.background_build
	_open_field = renderer.open_field_environment_active
	summer_cliff_banks = _open_field and renderer.summer_cliff_banks_enabled and renderer.floor_season() == OutOfBoundsFoliage.Season.SUMMER_SPRING
	winter_stair_drifts = _open_field and renderer.stair_nature_enabled and renderer.stair_stone_finish_enabled and renderer.floor_season() == OutOfBoundsFoliage.Season.WINTER and renderer.out_of_bounds_snow_amount > 0.0
	winter_cliff_drifts = _open_field and renderer.winter_cliff_snow_enabled and renderer.out_of_bounds_snow_amount > 0.0 and renderer.floor_season() == OutOfBoundsFoliage.Season.WINTER
	field_shoulder_height = EnvironmentGeometryPlan.floor_bottom() - DungeonData.ELEVATION_HEIGHT + 0.005
	set_meta("geometry_purpose", "out_of_bounds_scenery")
	shade_lift = renderer.out_of_bounds_shade_lift
	material = ShaderMaterial.new()
	material.shader = SHADER
	RockTextureSet.ensure()
	material.set_shader_parameter("rock_layers", RockTextureSet.layers)
	material.set_shader_parameter("macro_noise", RockTextureSet.macro)
	_settings = {
		"depth": maxf(0.0, renderer.out_of_bounds_lowland_depth),
		"rim": maxf(0.1, renderer.out_of_bounds_rim_width),
		"mountain": maxf(0.0, renderer.out_of_bounds_mountain_height),
		"rise": maxf(0.1, renderer.out_of_bounds_rise_distance),
		"south_fade": maxf(0.5, renderer.out_of_bounds_south_fade),
		"ledge": maxf(0.0, renderer.out_of_bounds_ledge_width),
	}
	if renderer.open_field_environment_active:
		# A shallow field below the unchanged floor plane, rather than a rocky rim.
		_settings.depth = renderer.open_field_bank_height
		_settings["bank_width"] = renderer.open_field_bank_width
		_settings.mountain = 0.3
		_settings.rim = 2.5
		_settings.rise = 3.0
		_settings.ledge = 0.0
	_configure_noise(renderer, layout_key(data))
	ground_level = -0.12 if renderer.open_field_environment_active else TerrainFillVisuals.wall_top_offset(0.1, 0.5)
	# Valley floors darken toward the lowland; crests lighten toward the map rim.
	material.set_shader_parameter("height_low", lowland_level())
	material.set_shader_parameter("height_high", ground_level + 0.1)
	shadows = renderer.out_of_bounds_cast_shadows
	map_rect = Rect2(Vector2(data.map_bounds.position) - Vector2.ONE * 0.5, Vector2(data.map_bounds.size))
	kept = renderer.kept_cells_for(data)
	for tile: Vector2i in data.tiles:
		if data.is_walkable(tile): _walkable_tiles[tile] = true
	if _open_field and renderer.stair_nature_enabled and renderer.stair_stone_finish_enabled:
		for tile: Vector2i in data.tiles:
			if data.get_tile(tile) != DungeonData.TileType.RAMP: continue
			var axis := Vector2i.RIGHT
			if data.ramp_tiles.has(tile): axis = data.ramp_segments[data.ramp_tiles[tile].segment].direction
			for direction: Vector2i in DungeonData.CARDINALS:
				if direction.x*axis.x+direction.y*axis.y != 0 or _walkable_tiles.has(tile+direction): continue
				stair_base_edges.append([tile,direction])
				if not _stair_edge_lookup.has(tile): _stair_edge_lookup[tile] = []
				_stair_edge_lookup[tile].append(direction)
	var rock_columns: Dictionary = {}
	for record in renderer.geometry_plan.get("elements", []):
		if record.has("columns"): rock_columns.merge(record.columns)
	for cell: Vector2i in rock_columns:
		for direction: Vector2i in DungeonData.CARDINALS:
			if _walkable_tiles.has(cell+direction): continue
			cliff_base_edges.append([cell,direction])
			if not _cliff_edge_lookup.has(cell): _cliff_edge_lookup[cell] = []
			_cliff_edge_lookup[cell].append(direction)
	for visual in renderer.fog_visuals:
		var instance: MeshInstance3D = visual.mesh
		if not instance.mesh.has_meta("plant_sites"): continue
		for site in instance.mesh.get_meta("plant_sites"):
			var position: Vector3 = instance.transform * site[0]
			var normal: Vector3 = site[1]
			var outside := Vector2i(floori(position.x+normal.x*0.65+0.5),floori(position.z+normal.z*0.65+0.5))
			if not _walkable_tiles.has(outside): cliff_growth_sites.append([position,normal,site[2]])
	if _open_field:
		for tile: Vector2i in data.tiles:
			if data.is_walkable(tile) and data.get_elevation(tile) == 0 and data.get_tile(tile) != DungeonData.TileType.RAMP:
				_lower_tiles[tile] = true
		for tile: Vector2i in _lower_tiles:
			var edges: Array[Vector2i] = []
			for direction: Vector2i in DungeonData.CARDINALS:
				if not kept.has(tile + direction): edges.append(direction)
			if not edges.is_empty(): _lower_edges[tile] = edges
	_lower_edge_index = await _index_edge_segments(_lower_edges,background_build)
	_cliff_edge_index = await _index_edge_segments(_cliff_edge_lookup,background_build)
	_stair_edge_index = await _index_edge_segments(_stair_edge_lookup,background_build) if winter_stair_drifts else {}
	if background_build != null and background_build.cancelled: return
	south_cut = map_rect.end.y
	var extent := float(renderer.out_of_bounds_extent)
	if renderer.open_field_environment_active: south_cut += extent
	region = Rect2(map_rect.position - Vector2.ONE * extent, Vector2(map_rect.size.x + 2.0 * extent, south_cut - (map_rect.position.y - extent)))
	# Only the south border rocks remain; where the terrain fades back to map
	# level near the southern edge it must sit on or above them. Each cell corner
	# takes the highest top of its neighboring external cells.
	# Kept layout rocks also give the rim its height, so the terrain edge meets
	# the top of the one-tile rock buffer instead of leaving a step open to the sky.
	for record in backdrop.records:
		if not record.external and not kept.has(record.cell): continue
		var cell: Vector2i = record.cell
		for corner in [cell, cell + Vector2i.RIGHT, cell + Vector2i.DOWN, cell + Vector2i.ONE]:
			_floor_corners[corner] = maxf(float(_floor_corners.get(corner, ground_level)), float(record.top))
	await _build_distance()
	if renderer.open_field_environment_active:
		# Terrain passes under bridges, but foliage still respects their footprint.
		var terrain_distance := _distance
		_distance = PackedFloat32Array() # The second build must not overwrite the terrain mask.
		var terrain_cells := kept
		kept = kept.duplicate()
		for tile: Vector2i in data.tiles:
			if data.is_walkable(tile): kept[tile] = true
		await _build_distance()
		_foliage_distance = _distance
		_distance = terrain_distance
		kept = terrain_cells
	if background_build != null and background_build.cancelled: return
	_columns = roundi(region.size.x / SPACING) + 1
	_rows = roundi(region.size.y / SPACING) + 1
	_heights.resize(_columns * _rows)
	_surface_heights.resize(_columns * _rows)
	await _fill_heights()
	if background_build != null and background_build.cancelled: return
	await _mark_quads()
	if background_build != null and background_build.cancelled: return
	await _build_chunks()
	set_meta("geometry_bounds", Rect2i(Vector2i(region.position.ceil()), Vector2i(region.size.floor())))


## Deterministic per-floor key from read-only layout positions.
static func layout_key(data: DungeonData) -> int:
	var spawn := data.player_spawn
	var stairs := data.stairs_position
	return posmod(spawn.x * 73856093 ^ spawn.y * 19349663 ^ stairs.x * 83492791 ^ stairs.y * 50331653, 1000003)


func _configure_noise(renderer: DungeonRenderer, layout: int) -> void:
	# Independent of generation RNG: visual seed plus the per-floor layout key.
	var feature := maxf(2.0, renderer.out_of_bounds_feature_size)
	var base_seed := posmod(renderer.floor_visual_seed * 7919 + layout * 31, 2147483647)
	_rolling.seed = base_seed + 17
	_rolling.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rolling.fractal_type = FastNoiseLite.FRACTAL_FBM
	_rolling.fractal_octaves = 4
	_rolling.fractal_gain = renderer.out_of_bounds_roughness
	_rolling.frequency = 1.0 / feature
	_ridged.seed = base_seed + 101
	_ridged.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridged.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridged.fractal_octaves = 4
	_ridged.fractal_gain = renderer.out_of_bounds_roughness
	_ridged.frequency = 1.0 / (feature * 1.3)


func _grid_point(column: int, row: int) -> Vector2:
	return region.position + Vector2(column, row) * SPACING


## Two-pass chamfer distance between cell centres over the region (kept cells 0).
func _build_distance() -> void:
	_distance_origin = Vector2i(floori(region.position.x), floori(region.position.y)) - Vector2i.ONE
	_distance_size = Vector2i(ceili(region.size.x), ceili(region.size.y)) + Vector2i.ONE * 3
	var w := _distance_size.x
	_distance.resize(w * _distance_size.y)
	var far := 1e6 if not kept.is_empty() else 0.0
	for y in range(_distance_size.y):
		if background_build != null and not await background_build.checkpoint(): return
		for x in range(w):
			_distance[y * w + x] = 0.0 if kept.has(_distance_origin + Vector2i(x, y)) else far
	if kept.is_empty(): return
	var forward := [[-1, 0, 1.0], [0, -1, 1.0], [-1, -1, 1.41421356], [1, -1, 1.41421356]]
	for y in range(_distance_size.y):
		if background_build != null and not await background_build.checkpoint(): return
		for x in range(w):
			_relax(x, y, forward)
	var backward := [[1, 0, 1.0], [0, 1, 1.0], [1, 1, 1.41421356], [-1, 1, 1.41421356]]
	for y in range(_distance_size.y - 1, -1, -1):
		if background_build != null and not await background_build.checkpoint(): return
		for x in range(w - 1, -1, -1):
			_relax(x, y, backward)


func _relax(x: int, y: int, steps: Array) -> void:
	var w := _distance_size.x
	var best := _distance[y * w + x]
	for step in steps:
		var nx: int = x + step[0]
		var ny: int = y + step[1]
		if nx < 0 or ny < 0 or nx >= w or ny >= _distance_size.y: continue
		best = minf(best, _distance[ny * w + nx] + step[2])
	_distance[y * w + x] = best


func _cell_distance(cell: Vector2i) -> float:
	var local := (cell - _distance_origin).clamp(Vector2i.ZERO, _distance_size - Vector2i.ONE)
	return _distance[local.y * _distance_size.x + local.x]


## Distance from a world XZ point to the edge of the kept layout cells.
func map_distance(x: float, z: float) -> float:
	return _sample_distance(x, z, _distance)


func foliage_distance(x: float, z: float) -> float:
	return _sample_distance(x, z, _foliage_distance if not _foliage_distance.is_empty() else _distance)


func _sample_distance(x: float, z: float, field: PackedFloat32Array) -> float:
	var cx := floori(x)
	var cz := floori(z)
	var tx := x - cx
	var tz := z - cz
	# This is sampled repeatedly while dressing the terrain. Share the axis
	# indices instead of constructing/clamping four Vector2i coordinates.
	var x0 := clampi(cx - _distance_origin.x, 0, _distance_size.x - 1)
	var x1 := clampi(cx + 1 - _distance_origin.x, 0, _distance_size.x - 1)
	var z0 := clampi(cz - _distance_origin.y, 0, _distance_size.y - 1) * _distance_size.x
	var z1 := clampi(cz + 1 - _distance_origin.y, 0, _distance_size.y - 1) * _distance_size.x
	var a := field[z0 + x0]
	var b := field[z0 + x1]
	var c := field[z1 + x0]
	var d := field[z1 + x1]
	return maxf(0.0, lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz) - 0.5)


func is_kept_point(x: float, z: float) -> bool:
	return kept.has(Vector2i(floori(x + 0.5), floori(z + 0.5)))


## Bilinear floor from cell-corner rock tops; the apron height elsewhere.
func floor_at(x: float, z: float) -> float:
	var fx := x + 0.5
	var fz := z + 0.5
	var cx := floori(fx)
	var cz := floori(fz)
	var tx := fx - cx
	var tz := fz - cz
	var a := float(_floor_corners.get(Vector2i(cx, cz), ground_level))
	var b := float(_floor_corners.get(Vector2i(cx + 1, cz), ground_level))
	var c := float(_floor_corners.get(Vector2i(cx, cz + 1), ground_level))
	var d := float(_floor_corners.get(Vector2i(cx + 1, cz + 1), ground_level))
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)


## Local distance-grid index of a cell coordinate, clamped to the grid.
func _local_x(cell_x: int) -> int:
	return clampi(cell_x - _distance_origin.x, 0, _distance_size.x - 1)


func _local_z(cell_z: int) -> int:
	return clampi(cell_z - _distance_origin.y, 0, _distance_size.y - 1) * _distance_size.x


## Heights for every grid vertex. Same result as height_at() plus the tuck drop,
## with the per-axis cell lookups hoisted out of the inner loop.
func _fill_heights() -> void:
	var ledge := float(_settings.ledge)
	var tucking := not _open_field and not kept.is_empty()
	var cx0 := PackedInt32Array(); var cx1 := PackedInt32Array(); var tx := PackedFloat32Array()
	var ux0 := PackedInt32Array(); var ux1 := PackedInt32Array()
	for column in range(_columns):
		var x := region.position.x + column * SPACING
		var cell := floori(x)
		cx0.append(_local_x(cell)); cx1.append(_local_x(cell + 1)); tx.append(x - cell)
		# Cells touching the vertex: one, or two when it lies on a cell edge.
		var edge := x + 0.5
		var on_edge := absf(edge - roundf(edge)) < 0.001
		ux0.append(_local_x(roundi(edge) - 1 if on_edge else floori(edge)))
		ux1.append(_local_x(roundi(edge) if on_edge else floori(edge)))
	for row in range(_rows):
		if background_build != null and not await background_build.checkpoint(): return
		var z := region.position.y + row * SPACING
		var cell_z := floori(z)
		var z0 := _local_z(cell_z)
		var z1 := _local_z(cell_z + 1)
		var tz := z - cell_z
		var edge_z := z + 0.5
		var on_edge_z := absf(edge_z - roundf(edge_z)) < 0.001
		var uz0 := _local_z(roundi(edge_z) - 1 if on_edge_z else floori(edge_z))
		var uz1 := _local_z(roundi(edge_z) if on_edge_z else floori(edge_z))
		for column in range(_columns):
			var a := _distance[z0 + cx0[column]]
			var b := _distance[z0 + cx1[column]]
			var c := _distance[z1 + cx0[column]]
			var d := _distance[z1 + cx1[column]]
			var t := tx[column]
			var distance := maxf(0.0, lerpf(lerpf(a, b, t), lerpf(c, d, t), tz) - 0.5)
			var x := region.position.x + column * SPACING
			var height := _surface(x, z, maxf(0.0, distance - ledge))
			_surface_heights[row * _columns + column] = height
			# Vertices with only kept cells around them sit under the edge rock:
			# the tucked strip slopes down there so it never shows above the rock.
			if tucking and _distance[uz0 + ux0[column]] == 0.0 and _distance[uz0 + ux1[column]] == 0.0 and _distance[uz1 + ux0[column]] == 0.0 and _distance[uz1 + ux1[column]] == 0.0:
				height -= TUCK_DROP
			_heights[row * _columns + column] = height


## Which grid quads the terrain draws: those outside kept cells, plus a strip one
## quad wide just inside kept cells along a terrain-owned neighbor, tucked under
## the edge rock so no crack opens along the shared edge.
func _mark_quads() -> void:
	var quad_columns := _columns - 1
	_quad_drawn.resize(quad_columns * (_rows - 1))
	_quad_drawn.fill(1)
	if _open_field or kept.is_empty(): return
	var own := PackedInt32Array(); var left := PackedInt32Array(); var right := PackedInt32Array(); var fx := PackedFloat32Array()
	for column in range(quad_columns):
		var x := region.position.x + (column + 0.5) * SPACING + 0.5
		var cell := floori(x)
		own.append(_local_x(cell)); left.append(_local_x(cell - 1)); right.append(_local_x(cell + 1)); fx.append(x - cell)
	for row in range(_rows - 1):
		if background_build != null and not await background_build.checkpoint(): return
		var z := region.position.y + (row + 0.5) * SPACING + 0.5
		var cell_z := floori(z)
		var own_z := _local_z(cell_z)
		var up_z := _local_z(cell_z - 1)
		var down_z := _local_z(cell_z + 1)
		var fz := z - cell_z
		for column in range(quad_columns):
			if _distance[own_z + own[column]] != 0.0: continue
			var f := fx[column]
			var tuck := (f < SPACING and _distance[own_z + left[column]] != 0.0) or (f > 1.0 - SPACING and _distance[own_z + right[column]] != 0.0) \
				or (fz < SPACING and _distance[up_z + own[column]] != 0.0) or (fz > 1.0 - SPACING and _distance[down_z + own[column]] != 0.0)
			if not tuck: _quad_drawn[row * quad_columns + column] = 0


## World height of the lowland floor, below the map rim.
func lowland_level() -> float:
	return ground_level - float(_settings.depth)


## Terrain surface height at a world XZ point (also defined over the map, for normals).
## The rim stays at map level at the edge, drops to the lowland over the rim width,
## and small ridged mountains rise from the lowland toward map level. Near the
## southern edge everything blends back up to the remaining border ground.
func height_at(x: float, z: float) -> float:
	# A flat ledge at map level runs along the layout before the rim drops.
	return _surface(x, z, maxf(0.0, map_distance(x, z) - float(_settings.ledge)))


func _surface(x: float, z: float, distance: float) -> float:
	if _open_field:
		# One continuous surface, including beneath every floor and bridge.
		# Meet the authored floor underside with a tiny overlap, then ease
		# into the field. Its recessed stone top lies below the 0.1 peaks.
		var rolling := clampf((_rolling.get_noise_2d(x, z) + 1.0) * 0.5, 0.0, 1.0)
		var ridged := clampf((_ridged.get_noise_2d(x, z) + 1.0) * 0.5, 0.0, 1.0)
		var shape := pow(lerpf(rolling, ridged, RIDGE_BLEND), PEAK_SHARPNESS)
		var field: float = lowland_level() + _settings.mountain * shape
		var height := lerpf(field_shoulder_height, field, smoothstep(0.0, float(_settings.bank_width), distance))
		var edge := _lower_edge_distance(x, z)
		if edge < float(_settings.bank_width):
			var tile := Vector2i(floori(x + 0.5), floori(z + 0.5))
			# Meet the topmost stone at the perimeter. A narrow, irregular
			# overlap embeds only the outer rim; tile centres stay uncovered.
			var reach := 0.23 + 0.06 * _rolling.get_noise_2d(x * 9.0, z * 9.0)
			var blend := 1.0 - smoothstep(0.0, reach if _lower_tiles.has(tile) else float(_settings.bank_width), edge)
			height = lerpf(height, 0.105, blend)
		return height + _cliff_snow_drift(x,z) if winter_cliff_drifts or summer_cliff_banks or winter_stair_drifts else height
	var south := smoothstep(south_cut - _settings.south_fade, south_cut, z)
	# Over and at the edge of kept cells: the rock buffer's height, no noise needed.
	# Just under the rock tops, so the terrain edge never shows as a lip above them.
	if distance <= 0.0:
		var edge := floor_at(x, z) - RIM_SINK
		# Near the southern edge the terrain still rests on the south border rocks.
		if south <= 0.0: return edge
		return lerpf(edge, maxf(floor_at(x, z) + CLEARANCE, ground_level), south)
	var rolling := clampf((_rolling.get_noise_2d(x, z) + 1.0) * 0.5, 0.0, 1.0)
	var ridged := clampf((_ridged.get_noise_2d(x, z) + 1.0) * 0.5, 0.0, 1.0)
	var shape := pow(lerpf(rolling, ridged, RIDGE_BLEND), PEAK_SHARPNESS)
	var mountains: float = _settings.mountain * smoothstep(0.0, _settings.rise, distance) * shape
	var drop := smoothstep(0.0, _settings.rim, distance)
	# The rim height only matters until the drop completes.
	var rim := floor_at(x, z) - RIM_SINK if drop < 1.0 else 0.0
	var height := lerpf(rim, lowland_level() + mountains, drop)
	if south <= 0.0: return height # Floor lookups only matter near the southern edge.
	return lerpf(height, maxf(floor_at(x, z) + CLEARANCE, ground_level), south)


func _cliff_snow_drift(x: float, z: float) -> float:
	var cell := Vector2i(floori(x+0.5),floori(z+0.5))
	if _walkable_tiles.has(cell) or not map_rect.grow(1.5).has_point(Vector2(x,z)): return 0.0
	var nearest := _nearest_segment(x,z,_cliff_edge_index.get(cell,[]))
	var stair_nearest := _nearest_segment(x,z,_stair_edge_index.get(cell,[])) if winter_stair_drifts else INF
	var drift := 0.0
	if nearest < 1.1 and (winter_cliff_drifts or summer_cliff_banks):
		var variation := 0.42+0.2*(_rolling.get_noise_2d(x*3.0,z*3.0)+1.0)*0.5
		drift = variation*(1.0-smoothstep(0.0,1.1,nearest))
	if winter_stair_drifts and stair_nearest < 0.9:
		var lumps := (_rolling.get_noise_2d(x*4.0,z*4.0)+1.0)*0.5
		var reach := 0.65+0.22*lumps
		var small := (0.12+0.08*lumps)*(1.0-smoothstep(0.0,reach,stair_nearest))
		drift = maxf(drift,small)
	return drift


## Exact distance to the exposed lower-floor perimeter, including around
## corners. Local lookup only; upper foundations and bridge decks get no fringe.
func _lower_edge_distance(x: float, z: float) -> float:
	if not map_rect.grow(1.5).has_point(Vector2(x, z)): return INF
	var cell := Vector2i(floori(x + 0.5), floori(z + 0.5))
	return _nearest_segment(x,z,_lower_edge_index.get(cell,[]))


static func _index_edge_segments(edges: Dictionary, budget: RefCounted = null) -> Dictionary:
	var result: Dictionary = {}
	var work := 0
	for tile: Vector2i in edges:
		if budget != null and work % 16 == 0 and not await budget.checkpoint(): return {}
		work += 1
		for dz in range(-1,2):
			for dx in range(-1,2): result[tile+Vector2i(dx,dz)] = []
	for cell: Vector2i in result:
		if budget != null and work % 16 == 0 and not await budget.checkpoint(): return {}
		work += 1
		var segments: Array[Vector3] = []
		# Preserve the former candidate order and exact half-integer positions.
		for dz in range(-1,2):
			for dx in range(-1,2):
				var tile := cell+Vector2i(dx,dz)
				for direction: Vector2i in edges.get(tile,[]):
					segments.append(Vector3(tile.x+direction.x*0.5,tile.y+direction.y*0.5,1.0 if direction.x != 0 else 0.0))
		result[cell] = segments
	return result


static func _nearest_segment(x: float, z: float, segments: Array) -> float:
	var nearest := INF
	for segment: Vector3 in segments:
		var across := absf(x-segment.x) if segment.z != 0.0 else absf(z-segment.y)
		var along := maxf(0.0,absf(z-segment.y)-0.5) if segment.z != 0.0 else maxf(0.0,absf(x-segment.x)-0.5)
		nearest = minf(nearest,sqrt(across*across+along*along))
	return nearest


func _grid_height(column: int, row: int) -> float:
	return _heights[clampi(row, 0, _rows - 1) * _columns + clampi(column, 0, _columns - 1)]


func _grid_normal(column: int, row: int) -> Vector3:
	var left := maxi(column - 1, 0)
	var right := mini(column + 1, _columns - 1)
	var up := maxi(row - 1, 0)
	var down := mini(row + 1, _rows - 1)
	var dx := (_grid_height(right, row) - _grid_height(left, row)) / (float(right - left) * SPACING)
	var dz := (_grid_height(column, down) - _grid_height(column, up)) / (float(down - up) * SPACING)
	return Vector3(-dx, 1.0, -dz).normalized()


## Quad index ranges [start, end) per chunk along one axis.
func _chunk_ranges(origin: float, count: int) -> Array[Vector2i]:
	var ranges: Array[Vector2i] = []
	var current := -1
	var begin := 0
	for index in range(count):
		var chunk := floori((origin + (index + 0.5) * SPACING) / CHUNK_SIZE)
		if chunk != current:
			if index > begin or current != -1: ranges.append(Vector2i(begin, index))
			current = chunk
			begin = index
	ranges.append(Vector2i(begin, count))
	return ranges.filter(func(r: Vector2i) -> bool: return r.y > r.x)


func _build_chunks() -> void:
	# Normals once for the whole grid (central differences, clamped at the edges),
	# from the undropped surface so the tucked strip does not bend edge lighting.
	var grid_normals := PackedVector3Array()
	grid_normals.resize(_columns * _rows)
	for row in range(_rows):
		if background_build != null and not await background_build.checkpoint(): return
		var up := maxi(row - 1, 0) * _columns
		var down := mini(row + 1, _rows - 1) * _columns
		var row_span := float(mini(row + 1, _rows - 1) - maxi(row - 1, 0)) * SPACING
		for column in range(_columns):
			var left := maxi(column - 1, 0)
			var right := mini(column + 1, _columns - 1)
			var dx := (_surface_heights[row * _columns + right] - _surface_heights[row * _columns + left]) / (float(right - left) * SPACING)
			var dz := (_surface_heights[down + column] - _surface_heights[up + column]) / row_span
			grid_normals[row * _columns + column] = Vector3(-dx, 1.0, -dz).normalized()
	var column_ranges := _chunk_ranges(region.position.x, _columns - 1)
	var row_ranges := _chunk_ranges(region.position.y, _rows - 1)
	# Quads over kept layout cells are skipped (see _mark_quads).
	for rows in row_ranges:
		for columns in column_ranges:
			if background_build != null and not await background_build.checkpoint(): return
			# Every grid vertex of the block, row by row; quads inside the map are
			# simply not indexed, so their vertices are never drawn.
			var width: int = columns.y - columns.x + 1
			var height: int = rows.y - rows.x + 1
			var vertices := PackedVector3Array()
			var normals := PackedVector3Array()
			vertices.resize(width * height)
			normals.resize(width * height)
			for r in range(height):
				if background_build != null and not await background_build.checkpoint(): return
				var row: int = rows.x + r
				var z := region.position.y + row * SPACING
				for c in range(width):
					var column: int = columns.x + c
					vertices[r * width + c] = Vector3(region.position.x + column * SPACING, _heights[row * _columns + column], z)
					normals[r * width + c] = grid_normals[row * _columns + column]
			var indices := PackedInt32Array()
			indices.resize((width - 1) * (height - 1) * 6)
			var count := 0
			for r in range(height - 1):
				if background_build != null and not await background_build.checkpoint(): return
				for c in range(width - 1):
					if _quad_drawn[(rows.x + r) * (_columns - 1) + columns.x + c] == 0: continue
					var a := r * width + c
					# Godot front faces are clockwise seen from the normal side.
					indices[count] = a
					indices[count + 1] = a + 1
					indices[count + 2] = a + width
					indices[count + 3] = a + 1
					indices[count + 4] = a + width + 1
					indices[count + 5] = a + width
					count += 6
			if count == 0: continue
			indices.resize(count)
			_add_skirts(columns, rows, vertices, normals, indices)
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var corner := _grid_point(columns.x, rows.x)
			var key := Vector2i(floori((corner.x + SPACING * 0.5) / CHUNK_SIZE), floori((corner.y + SPACING * 0.5) / CHUNK_SIZE))
			var node := MeshInstance3D.new()
			node.name = "OutOfBoundsTerrain_%d_%d" % [key.x, key.y]
			node.mesh = mesh
			node.material_override = material
			# Ridge shadows are what make the lowland readable from above.
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.set_meta("geometry_purpose", "out_of_bounds_scenery")
			add_child(node)
			chunks.append(node)
			diagnostics.vertices += vertices.size()
			diagnostics.triangles += indices.size() / 3
			diagnostics.max_height = maxf(diagnostics.max_height, mesh.get_aabb().end.y)
	diagnostics.mesh_nodes = chunks.size()


func _add_skirts(columns: Vector2i, rows: Vector2i, vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> void:
	# Close the outer west/north/east edges below the lowland, so no gap opens
	# behind the last mountains at the end of the region.
	var edges: Array = []
	for row in range(rows.x, rows.y):
		if columns.x == 0: edges.append([Vector2i(0, row + 1), Vector2i(0, row), Vector3.LEFT])
		if columns.y == _columns - 1: edges.append([Vector2i(_columns - 1, row), Vector2i(_columns - 1, row + 1), Vector3.RIGHT])
	if rows.x == 0:
		for column in range(columns.x, columns.y): edges.append([Vector2i(column, 0), Vector2i(column + 1, 0), Vector3.FORWARD])
	var base_height := skirt_base()
	for edge in edges:
		var a: Vector2i = edge[0]
		var b: Vector2i = edge[1]
		var outward: Vector3 = edge[2]
		var pa := _grid_point(a.x, a.y)
		var pb := _grid_point(b.x, b.y)
		var base := vertices.size()
		vertices.append_array([Vector3(pa.x, _grid_height(a.x, a.y), pa.y), Vector3(pb.x, _grid_height(b.x, b.y), pb.y), Vector3(pa.x, base_height, pa.y), Vector3(pb.x, base_height, pb.y)])
		normals.append_array([outward, outward, outward, outward])
		for triangle in [[base, base + 1, base + 2], [base + 1, base + 3, base + 2]]:
			var cross := (vertices[triangle[1]] - vertices[triangle[0]]).cross(vertices[triangle[2]] - vertices[triangle[0]])
			if cross.dot(outward) > 0.0: triangle = [triangle[0], triangle[2], triangle[1]]
			indices.append_array(triangle)


func apply_shade(shade: Color) -> void:
	if material == null: return
	# Distant terrain is sky-lit: lift the border palette toward white by a fixed share.
	_shade = shade.lerp(Color.WHITE, shade_lift)
	_shade.a = 1.0
	material.set_shader_parameter("fog_shade", Vector3(_shade.r, _shade.g, _shade.b))
	for child in get_children():
		if child is OutOfBoundsFoliage: child.apply_shade(_shade)
		if child is OutOfBoundsStones: child.apply_shade(_shade,material.get_shader_parameter("snow_amount"))


func current_shade() -> Color:
	return _shade


func skirt_base() -> float:
	return minf(CaveTerrainBackdrop.GROUND_BASE, lowland_level() - 2.0)
