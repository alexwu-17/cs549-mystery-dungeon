class_name ModularDungeonVisuals
extends RefCounted
## Source assets stay unchanged; split surfaces are shared between tile instances.
const FLOOR: Mesh = preload("res://assets/environment/modular_dungeon/floor.obj")
const FLOOR_WALL: Mesh = preload("res://assets/environment/modular_dungeon/floor_wall.obj")
const CORNER: Mesh = preload("res://assets/environment/modular_dungeon/floor_corner.obj")
const WALL: Mesh = preload("res://assets/environment/modular_dungeon/wall.obj")
const RAMP: Mesh = preload("res://assets/environment/modular_dungeon/up_stairs.obj")
## Wooden bridge tile (deck plus four railing posts and two rails), same 2-unit source grid.
const BRIDGE: Mesh = preload("res://assets/environment/bridge/bridge.obj")
## Same deck with a sagging rail and a loose plank; walks exactly like BRIDGE.
const BRIDGE_BROKEN: Mesh = preload("res://assets/environment/bridge/bridge_broken.obj")
const SOURCE_SCALE: float = 0.5
const FLOOR_TOP: float = 0.217668
const FLOOR_COLOR: Color = Color("#C5BA9C")
const WALL_COLOR: Color = Color("#848590")
const FILL_COLOR: Color = Color("#6A6D78")
static var surfaces: Dictionary = {}
static var fog_materials: Dictionary = {}
static var tread_heights: Dictionary = {}
static var ramp_meshes: Dictionary = {}
static var _ramp_clearance_fraction: float = -1.0

static func ramp_mesh(tile_count: int, seal_seams: bool = true) -> ArrayMesh:
	var key := Vector2i(tile_count, int(seal_seams))
	if not ramp_meshes.has(key):
		var mesh := ArrayMesh.new()
		var bounds := RAMP.get_aabb()
		var rise := DungeonData.ELEVATION_HEIGHT / tile_count
		var scale := Vector3(DungeonData.TILE_SIZE / bounds.size.x, rise / bounds.size.y, DungeonData.TILE_SIZE / bounds.size.z)
		var normal_basis := Basis.from_scale(scale).inverse().transposed()
		# One complete staircase per tile, stepped upward along canonical +X.
		# Shared mesh keeps fog/occlusion operating on the complete transition.
		for tile in range(tile_count):
			for surface in range(RAMP.get_surface_count()):
				var arrays := RAMP.surface_get_arrays(surface).duplicate(true)
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
				for index in range(vertices.size()):
					vertices[index] = (vertices[index] - Vector3(bounds.position.x, bounds.position.y, bounds.get_center().z)) * scale + Vector3(tile * DungeonData.TILE_SIZE, tile * rise, 0)
					if not normals.is_empty(): normals[index] = (normal_basis * normals[index]).normalized()
				for index in range(0, tangents.size(), 4):
					var tangent := (Vector3(tangents[index], tangents[index + 1], tangents[index + 2]) * scale).normalized()
					tangents[index] = tangent.x
					tangents[index + 1] = tangent.y
					tangents[index + 2] = tangent.z
				arrays[Mesh.ARRAY_VERTEX] = vertices
				arrays[Mesh.ARRAY_NORMAL] = normals
				arrays[Mesh.ARRAY_TANGENT] = tangents
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				mesh.surface_set_material(mesh.get_surface_count() - 1, RAMP.surface_get_material(surface))
		if seal_seams:
			# Continuous masonry below the four authored treads in each copy.
			# Adjacent columns share faces and close recessed/beveled model ends.
			var backing := SurfaceTool.new()
			backing.begin(Mesh.PRIMITIVE_TRIANGLES)
			var steps := tile_count * 4
			var run := DungeonData.TILE_SIZE / 4.0
			var bottom := -0.16 * DungeonData.TILE_SIZE
			for step in range(steps):
				var top := (step + 1) * rise / 4.0 - minf(0.06 * rise, 0.04 * DungeonData.TILE_SIZE)
				if step == steps - 1: top = DungeonData.ELEVATION_HEIGHT - 0.02 * DungeonData.TILE_SIZE
				var block := BoxMesh.new()
				block.size = Vector3(run, top - bottom, DungeonData.TILE_SIZE)
				backing.append_from(block, 0, Transform3D(Basis.IDENTITY, Vector3((step + 0.5) * run, (top + bottom) / 2.0, 0)))
			backing.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, RAMP.surface_get_material(0))
		ramp_meshes[key] = mesh
	return ramp_meshes[key]

static func tread_fraction(index: int, tile_count: int) -> float:
	# Sample actual tread centers once per footprint, without physics bodies.
	var key := Vector2i(index, tile_count)
	if not tread_heights.has(key):
		var bounds := RAMP.get_aabb()
		var x := bounds.position.x + bounds.size.x * (index + 0.5) / tile_count
		var origin := Vector3(x, bounds.end.y + 1.0, bounds.get_center().z)
		var height := bounds.position.y
		var faces := RAMP.get_faces()
		for triangle in range(0, faces.size(), 3):
			var hit = Geometry3D.ray_intersects_triangle(origin, Vector3.DOWN, faces[triangle], faces[triangle + 1], faces[triangle + 2])
			if hit != null: height = maxf(height, hit.y)
		tread_heights[key] = (height - bounds.position.y) / bounds.size.y
	return tread_heights[key]


static func surface_mesh(source: Mesh, index: int) -> ArrayMesh:
	var key := "%s:%d" % [source.get_instance_id(), index]
	if not surfaces.has(key):
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(index))
		mesh.surface_set_material(0, source.surface_get_material(index))
		surfaces[key] = mesh
	return surfaces[key]

static func materials(source: Material, dim: Color, other: Color, albedo: Color) -> Array[Material]:
	var key := "%s:%s:%s:%s" % [source.get_instance_id() if source != null else 0, dim, other, albedo]
	if not fog_materials.has(key):
		var bright: StandardMaterial3D = source.duplicate() if source is StandardMaterial3D else StandardMaterial3D.new()
		bright.albedo_color = albedo
		var dark: StandardMaterial3D = bright.duplicate()
		dark.albedo_color = bright.albedo_color * dim
		var distant: StandardMaterial3D = bright.duplicate()
		distant.albedo_color = bright.albedo_color * other
		fog_materials[key] = [bright, dark, distant]
	var result: Array[Material] = []
	result.assign(fog_materials[key])
	return result


static func ramp_clearance_height(tile_count: int) -> float:
	# Cache the authored treads' maximum height above their logical slope once.
	if _ramp_clearance_fraction < 0.0:
		_ramp_clearance_fraction = 0.0
		var bounds := RAMP.get_aabb()
		for vertex in RAMP.get_faces():
			var along := (vertex.x-bounds.position.x)/bounds.size.x
			var height := (vertex.y-bounds.position.y)/bounds.size.y
			_ramp_clearance_fraction = maxf(_ramp_clearance_fraction,height-along)
	return _ramp_clearance_fraction * DungeonData.ELEVATION_HEIGHT / tile_count


static var _bridge_decks: Dictionary = {}
## Surface index of a bridge model's deck: the only part reaching below the deck top.
static func bridge_deck_surface(mesh: Mesh = BRIDGE) -> int:
	return int(_bridge_deck(mesh).x)


## Source-space height of a bridge model's walking surface.
static func bridge_deck_top(mesh: Mesh = BRIDGE) -> float:
	return _bridge_deck(mesh).y


static func _bridge_deck(mesh: Mesh) -> Vector2:
	var key := mesh.get_instance_id()
	if not _bridge_decks.has(key):
		var lowest := 0
		for index in range(mesh.get_surface_count()):
			if surface_bounds(mesh, index).position.y < surface_bounds(mesh, lowest).position.y: lowest = index
		_bridge_decks[key] = Vector2(lowest, surface_bounds(mesh, lowest).end.y)
	return _bridge_decks[key]


## A railing post surface of the bridge model (tall and narrow).
static func bridge_post_surface(mesh: Mesh = BRIDGE) -> int:
	for index in range(mesh.get_surface_count()):
		var bounds := surface_bounds(mesh, index)
		if bounds.size.y > 0.9 and bounds.size.x < 0.3 and bounds.size.z < 0.3: return index
	return 0


static func surface_bounds(mesh: Mesh, index: int) -> AABB:
	var vertices: PackedVector3Array = mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]
	var bounds := AABB(vertices[0], Vector3.ZERO)
	for vertex in vertices: bounds = bounds.expand(vertex)
	return bounds

## Only the loose fallen rail on the broken model uses this material slot.
static var _loose_bridge_surface := -2
static var _loose_bridge_axis := Vector3.ZERO
static func bridge_loose_plank_surface() -> int:
	if _loose_bridge_surface != -2: return _loose_bridge_surface
	_loose_bridge_surface = -1
	for surface in range(BRIDGE_BROKEN.get_surface_count()):
		var material := BRIDGE_BROKEN.surface_get_material(surface)
		if material != null and material.resource_name == "Material.019":
			_loose_bridge_surface = surface
			break
	return _loose_bridge_surface
static func bridge_loose_plank_axis() -> Vector3:
	if not _loose_bridge_axis.is_zero_approx(): return _loose_bridge_axis
	var surface := bridge_loose_plank_surface()
	if surface < 0: return Vector3.BACK
	var unique: Dictionary = {}
	for point: Vector3 in BRIDGE_BROKEN.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]: unique[point] = true
	var center := Vector3.ZERO
	for point: Vector3 in unique: center += point/unique.size()
	# Principal horizontal axis of the actual fallen fragment, not the deck.
	var axis := Vector3.BACK
	for iteration in range(8):
		var next := Vector3.ZERO
		for point: Vector3 in unique:
			var offset := point-center
			offset.y = 0.0
			next += offset*offset.dot(axis)
		axis = next.normalized()
	_loose_bridge_axis = axis
	return axis
