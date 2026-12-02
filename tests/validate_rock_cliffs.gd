extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")
func _initialize() -> void: call_deferred("validate")
func validate() -> void:
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	var triangles := 0
	var stones := 0
	var sections := 0
	var build_usec := 0
	for seed_value in [4,7]:
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon()
		data.update_fog(data.player_spawn)
		var snapshot := Snapshots.snapshot(data)
		var state: int = TestDungeonFactory.rng.state
		var reachable := TestDungeonFactory.reachable_tiles(data)
		for floor_value in [1,3]:
			renderer.floor_number = floor_value
			assert(renderer.render_dungeon(data) and renderer.geometry_diagnostics.validated)
			assert(not renderer.geometry_diagnostics.fallback)
			for visual in renderer.fog_visuals:
				if visual.get("plan_id", "").is_empty(): continue
				for states in visual.materials:
					for material: StandardMaterial3D in states:
						assert(material.albedo_texture == null and not material.normal_enabled)
						assert(material.has_meta("rock_vertex_tint"))
			var covered: Dictionary = {}
			for record in renderer.geometry_plan.elements:
				if not record.has("columns"): continue
				sections += 1
				assert(record.cells.size() == record.columns.size())
				assert(is_equal_approx(record.bounds.size.y,DungeonData.ELEVATION_HEIGHT))
				for cell: Vector2i in record.cells:
					assert(not covered.has(cell))
					covered[cell] = true
					assert(not EnvironmentGeometryPlan.any_bridge_tile(data,cell))
				var started := Time.get_ticks_usec()
				var mesh := RockCliffs.mesh(record,renderer.floor_visual_seed)
				build_usec += Time.get_ticks_usec()-started
				var arrays := mesh.surface_get_arrays(0)
				assert(arrays[Mesh.ARRAY_VERTEX] == RockCliffs.mesh(record,renderer.floor_visual_seed).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
				var material: StandardMaterial3D = mesh.surface_get_material(0)
				assert(material.albedo_texture == null and not material.normal_enabled and material.vertex_color_use_as_albedo)
				assert(EnvironmentGeometryPlan.same_bounds(AABB(record.bounds.position,record.bounds.size),AABB(mesh.get_aabb().position+record.bounds.get_center(),mesh.get_aabb().size)))
				var colors: Dictionary = {}
				for color: Color in arrays[Mesh.ARRAY_COLOR]: colors[color] = true
				assert(colors.size() > 5)
				triangles += mesh.get_faces().size()/3
				stones += int(mesh.get_meta("stone_count"))
				assert(mesh.get_faces().size()/3 < record.cells.size()*400)
			for tile: Vector2i in data.tiles:
				if EnvironmentGeometryPlan.upper_room(data,tile): assert(covered.has(tile))
			assert(snapshot == Snapshots.snapshot(data) and TestDungeonFactory.rng.state == state)
			assert(reachable == TestDungeonFactory.reachable_tiles(data))
		# Seed changes alter formations, while disabling restores layered supports.
		var record: Dictionary = renderer.geometry_plan.elements[0]
		assert(RockCliffs.mesh(record,1).get_faces() != RockCliffs.mesh(record,2).get_faces())
		renderer.procedural_rock_cliffs_enabled = false
		assert(renderer.render_dungeon(data) and not renderer.geometry_plan.options.rocks)
		var layers := 0
		for element in renderer.geometry_plan.elements:
			if element.purpose == EnvironmentGeometryPlan.FOUNDATION:
				layers += 1
				assert(not element.has("columns") and element.has("cliff_offsets"))
		assert(layers > 0)
		renderer.procedural_rock_cliffs_enabled = true
	# Irregular footprints remain irregular: no room-bounding-box rock filler.
	var irregular := DungeonData.new()
	irregular.rooms = [Rect2i(0,0,3,3)]
	irregular.room_elevations = [1]
	for cell: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(0,1),Vector2i(0,2)]:
		irregular.set_tile(cell,DungeonData.TileType.FLOOR,1)
	var pieces := EnvironmentGeometryPlan.required(irregular,1.0,true,true,true)
	assert(pieces.size() == 1 and pieces[0].cells.size() == 5)
	RockCliffs.prepare(pieces)
	var shape := RockCliffs.mesh(pieces[0],7)
	for vertex: Vector3 in shape.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var inside := false
		var world: Vector3 = vertex + pieces[0].bounds.get_center()
		for bounds: AABB in pieces[0].columns.values():
			if bounds.grow(0.0001).has_point(world): inside = true
		assert(inside)
	assert(stones > 100 and sections > 4)
	print("PASS: rock cliffs, combined sections=",sections," stones=",stones," triangles=",triangles," across 4 renders; build_ms=",build_usec/1000.0,"; deterministic solid-colour geometry, unchanged footprint/topology/RNG and rollback")
	quit()
