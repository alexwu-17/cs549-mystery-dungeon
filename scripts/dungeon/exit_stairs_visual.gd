extends RefCounted
## World-fixed stairwell with a raised lip and a genuine below-floor descent.
## The renderer leaves an opening beneath this mesh. No camera transforms.
const WELL_BOTTOM: float = -0.23
const TREAD_DROP: float = 0.064 # Half the previous iteration's 0.128 risers.
const TOP_TREAD: float = 0.121
static var _mesh: ArrayMesh
static var _surround: ArrayMesh

static func mesh() -> ArrayMesh:
	if _mesh != null: return _mesh
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Keep the original illustration's approximately 0.8-tile footprint.
	_box(surface, Vector3(0, WELL_BOTTOM - 0.006, 0), Vector3(0.76, 0.012, 0.66), Color(0.035, 0.04, 0.055))
	var wall_height := 0.17 - WELL_BOTTOM
	var wall_center := (0.17 + WELL_BOTTOM) / 2.0
	for z in [-0.35, 0.35]:
		_box(surface, Vector3(0, wall_center, z), Vector3(0.82, wall_height, 0.08), Color(0.27, 0.29, 0.35))
	for x in [-0.37, 0.37]:
		_box(surface, Vector3(x, wall_center, 0), Vector3(0.08, wall_height, 0.62), Color(0.25, 0.27, 0.33))
	# Four solid treads, progressively darker toward the bottom of the well.
	for index in range(4):
		var top := TOP_TREAD - (3 - index) * TREAD_DROP
		var height := top - WELL_BOTTOM
		var shade := 0.09 + index * 0.045
		# Span the full opening, overlapping the side walls by 0.01 at each
		# end: the highest step cannot detach from the right-hand wall.
		_box(surface, Vector3(-0.255 + index * 0.17, WELL_BOTTOM + height / 2.0, 0), Vector3(0.172, height, 0.64), Color(shade, shade * 1.06, shade * 1.22))
	_mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.set_meta("rock_vertex_tint", true)
	_mesh.surface_set_material(0, material)
	return _mesh

static func surround() -> ArrayMesh:
	if _surround != null: return _surround
	# Cut the opening out of the actual floor relief, retaining its heights,
	# normals and UVs. A flat box here creates a raised square at tile edges.
	_surround = ArrayMesh.new()
	var source := ModularDungeonVisuals.FLOOR
	for surface_index in range(source.get_surface_count()):
		var arrays := source.surface_get_arrays(surface_index)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var output := SurfaceTool.new()
		output.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Source coordinates are twice world size. Cuts end inside the walls.
		for rect: Rect2 in [Rect2(-1,-1,2,0.34), Rect2(-1,0.66,2,0.34), Rect2(-1,-0.66,0.30,1.32), Rect2(0.70,-0.66,0.30,1.32)]:
			for triangle in range(0, indices.size(), 3):
				var polygon: Array = []
				for corner in range(3):
					var index := indices[triangle + corner]
					polygon.append({"p": vertices[index], "n": normals[index], "uv": uvs[index]})
				polygon = _clip(polygon, 0, rect.position.x, true)
				polygon = _clip(polygon, 0, rect.end.x, false)
				polygon = _clip(polygon, 2, rect.position.y, true)
				polygon = _clip(polygon, 2, rect.end.y, false)
				for fan in range(1, polygon.size() - 1):
					for point: Dictionary in [polygon[0], polygon[fan], polygon[fan + 1]]:
						output.set_normal(point.n.normalized())
						output.set_uv(point.uv)
						output.add_vertex(point.p)
		output.commit(_surround)
		_surround.surface_set_material(surface_index, source.surface_get_material(surface_index))
	return _surround

static func _clip(polygon: Array, axis: int, boundary: float, keep_above: bool) -> Array:
	var result: Array = []
	if polygon.is_empty(): return result
	var previous: Dictionary = polygon.back()
	var previous_inside: bool = previous.p[axis] >= boundary if keep_above else previous.p[axis] <= boundary
	for current: Dictionary in polygon:
		var inside: bool = current.p[axis] >= boundary if keep_above else current.p[axis] <= boundary
		if inside != previous_inside:
			var fraction: float = (boundary - previous.p[axis]) / (current.p[axis] - previous.p[axis])
			result.append({"p": previous.p.lerp(current.p, fraction), "n": previous.n.lerp(current.n, fraction), "uv": previous.uv.lerp(current.uv, fraction)})
		if inside: result.append(current)
		previous = current
		previous_inside = inside
	return result

static func _box(surface: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	var arrays := box.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for index in indices:
		surface.set_color(color)
		surface.set_normal(normals[index])
		surface.add_vertex(vertices[index] + center)
