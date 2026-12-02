class_name CliffFoundation
extends RefCounted
## Shared corner offsets keep adjoining cliff faces joined. Recesses stay inside
## the support contract; full-width band ends retain the exact support bounds.
const PURPOSES = [EnvironmentGeometryPlan.FOUNDATION, EnvironmentGeometryPlan.WALKWAY, EnvironmentGeometryPlan.TERRACE]
const CORNERS = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]

static func prepare(elements: Array) -> void:
	var columns: Dictionary = {}
	for record in elements:
		if record.purpose not in PURPOSES: continue
		if not columns.has(record.cell): columns[record.cell] = []
		columns[record.cell].append(record.bounds)
	for record in elements:
		if record.purpose not in PURPOSES: continue
		var offsets: Array[Vector2] = []
		for corner: Vector2i in CORNERS:
			var vertex: Vector2i = record.cell + corner
			var occupied: Array[bool] = []
			for delta: Vector2i in [Vector2i(-1,-1), Vector2i(0,-1), Vector2i(-1,0), Vector2i.ZERO]:
				var solid := false
				for bounds: AABB in columns.get(vertex + delta, []):
					if bounds.position.y < record.bounds.get_center().y and bounds.end.y > record.bounds.get_center().y: solid = true
				occupied.append(solid)
			var shift := Vector2.ZERO
			if not occupied[0] and not occupied[2]: shift.x = 1.0
			if not occupied[1] and not occupied[3]: shift.x = -1.0
			if not occupied[0] and not occupied[1]: shift.y = 1.0
			if not occupied[2] and not occupied[3]: shift.y = -1.0
			offsets.append(shift)
		record["cliff_offsets"] = offsets

static func mesh(record: Dictionary) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size: Vector3 = record.bounds.size
	var rings: Array[PackedVector3Array] = []
	# Predominantly vertical bands with a narrow lower ledge. No per-tile jitter.
	var layers := maxi(1, roundi(size.y / (DungeonData.ELEVATION_HEIGHT / 3.0)))
	for layer in range(layers):
		for band in [Vector2(0, 0), Vector2(0.12, 0.035), Vector2(0.86, 0.025), Vector2(1, 0)]:
			if layer > 0 and band.x == 0: continue
			var ring := PackedVector3Array()
			for index in range(4):
				var corner: Vector2i = CORNERS[index]
				var shift: Vector2 = record.cliff_offsets[index] * band.y
				var height: float = -size.y * 0.5 + (layer + band.x) * size.y / layers
				ring.append(Vector3(corner.x - 0.5 + shift.x, height, corner.y - 0.5 + shift.y))
			rings.append(ring)
	for band in range(rings.size() - 1):
		for edge in range(4):
			var next := (edge + 1) % 4
			var outward := Vector3([0,1,0,-1][edge], 0, [-1,0,1,0][edge])
			CaveRockSlopes.emit(tool, rings[band][edge], rings[band][next], rings[band+1][next], outward)
			CaveRockSlopes.emit(tool, rings[band][edge], rings[band+1][next], rings[band+1][edge], outward)
	for cap in [0, rings.size()-1]:
		var ring := rings[cap]
		var normal := Vector3.DOWN if cap == 0 else Vector3.UP
		CaveRockSlopes.emit(tool, ring[0], ring[1], ring[2], normal)
		CaveRockSlopes.emit(tool, ring[0], ring[2], ring[3], normal)
	var result := tool.commit()
	result.surface_set_material(0, TerrainFillVisuals.material())
	return result
