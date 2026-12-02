extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")
func _initialize() -> void: call_deferred("validate")
func foliage_signature(renderer: DungeonRenderer) -> Array:
	for child in renderer.out_of_bounds_scenery.get_children():
		if child is OutOfBoundsFoliage: return child.placements.duplicate(true)
	return []
func floor_signature(renderer: DungeonRenderer) -> Array:
	var result: Array = []
	for visual in renderer.fog_visuals:
		if visual.purpose in ["floor","ramp","bridge_rail","stairs_marker"]:
			result.append([visual.purpose,visual.tiles,visual.mesh.transform,visual.mesh.mesh.get_faces()])
	return result
func validate() -> void:
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	var widened := 0
	for seed_value in [4,7]:
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon()
		data.update_fog(data.player_spawn)
		var before := Snapshots.snapshot(data)
		var state: int = TestDungeonFactory.rng.state
		for floor_value in [1,3]:
			renderer.floor_number = floor_value
			renderer.rock_upper_expansion = 0.0
			assert(renderer.render_dungeon(data))
			var ground := renderer.out_of_bounds_scenery._heights.duplicate()
			var plants := foliage_signature(renderer)
			var floors := floor_signature(renderer)
			var lower: Dictionary = {}
			for visual in renderer.fog_visuals:
				if not visual.mesh.mesh.has_meta("stone_count"): continue
				var positions: Dictionary = {}
				for vertex: Vector3 in visual.mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					if vertex.y < -DungeonData.ELEVATION_HEIGHT*0.5+1.8: positions[vertex] = true
				lower[visual.plan_id] = positions
			renderer.rock_upper_expansion = 0.36
			assert(renderer.render_dungeon(data) and renderer.geometry_diagnostics.validated)
			assert(not renderer.geometry_diagnostics.fallback)
			assert(renderer.out_of_bounds_scenery._heights == ground)
			assert(foliage_signature(renderer) == plants and floor_signature(renderer) == floors)
			var records: Dictionary = {}
			for record in renderer.geometry_plan.elements: records[record.id] = record
			for visual in renderer.fog_visuals:
				var mesh: Mesh = visual.mesh.mesh
				if not mesh.has_meta("upper_expansion"): continue
				var record: Dictionary = records[visual.plan_id]
				var positions: Dictionary = {}
				var high := -INF
				var mesh_arrays := mesh.surface_get_arrays(0)
				var mesh_vertices: PackedVector3Array = mesh_arrays[Mesh.ARRAY_VERTEX]
				var mesh_colors: PackedColorArray = mesh_arrays[Mesh.ARRAY_COLOR]
				for index in range(mesh_vertices.size()):
					var vertex := mesh_vertices[index]
					var world: Vector3 = vertex+record.bounds.get_center()
					high = maxf(high,world.y)
					# The dark backing must stay beneath the floor underside.
					if mesh_colors[index].r < 0.3 and world.y > 2.8:
						assert(world.y <= EnvironmentGeometryPlan.floor_bottom()+0.0001)
					if vertex.y < -DungeonData.ELEVATION_HEIGHT*0.5+1.8: positions[vertex] = true
					if world.y > 2.85 and not record.bounds.grow(0.0001).has_point(world):
						var cell := Vector2i(floori(world.x+0.5),floori(world.z+0.5))
						assert(not data.is_walkable(cell) or record.columns.has(cell))
				assert(positions == lower[visual.plan_id])
				assert(high > RockCliffs.floor_rim_height()-0.01)
				assert(high <= RockCliffs.floor_rim_height()+0.0001)
				assert(RockCliffs.expansion_envelope(record,0.36).grow(0.0001).encloses(record.visual_bounds))
				widened += 1
			assert(before == Snapshots.snapshot(data) and TestDungeonFactory.rng.state == state)
	# Independent ray samples at the join: outside remains sealed and below
	# the imported floor; inside, the original floor is always the top layer.
	var fixture := DungeonData.new()
	fixture.rooms = [Rect2i(0,0,2,2)]
	fixture.room_elevations = [1]
	for cell: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]: fixture.set_tile(cell,DungeonData.TileType.FLOOR,1)
	var pieces := EnvironmentGeometryPlan.required(fixture,1.0,true,true,true)
	RockCliffs.prepare(pieces,fixture)
	var section: Dictionary = pieces[0]
	var rock := RockCliffs.mesh(section,7,false,true,0.36)
	var faces := rock.get_faces()
	for loop: Array in RockCliffs.boundary_loops(section.columns):
		for edge in loop:
			var n := Vector3(edge.normal.x,0,edge.normal.y)
			for along in [0.125,0.375,0.625,0.875]:
				var p := Vector3(lerpf(edge.a.x,edge.b.x,along)-0.5,0,lerpf(edge.a.y,edge.b.y,along)-0.5)
				var outside := p+n*0.002
				var inside := p-n*0.03
				var outer_height := ray_height(faces,section.bounds.get_center(),outside)
				var inner_height := ray_height(faces,section.bounds.get_center(),inside)
				assert(outer_height >= RockCliffs.floor_rim_height()-0.008 and outer_height < RockCliffs.floor_rim_height())
				var source := ModularDungeonVisuals.FLOOR.get_faces().duplicate()
				var shift := Vector3(edge.cell.x,3.1-ModularDungeonVisuals.FLOOR_TOP*0.5,edge.cell.y)
				for i in range(source.size()): source[i] *= 0.5
				for delta in [0.001,0.01,0.02,0.03,0.06,0.1]:
					var query: Vector3 = p-n*delta
					assert(ray_height(source,shift,query) > ray_height(faces,section.bounds.get_center(),query))
	assert(widened > 4)
	print("PASS: upper stone expansion and tile-rim blend, unchanged lower geometry/hills/foliage/floors/bridges/RNG, clearance and zero-width rollback across summer/winter")
	quit()


func ray_height(faces: PackedVector3Array, shift: Vector3, point: Vector3) -> float:
	var top := -INF
	for index in range(0,faces.size(),3):
		var hit = Geometry3D.ray_intersects_triangle(Vector3(point.x,4.0,point.z),Vector3.DOWN,faces[index]+shift,faces[index+1]+shift,faces[index+2]+shift)
		if hit != null: top = maxf(top,hit.y)
	return top
