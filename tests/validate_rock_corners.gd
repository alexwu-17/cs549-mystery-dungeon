extends SceneTree
func _initialize() -> void: call_deferred("validate")
func validate() -> void:
	var corner_count := 0
	for cells: Array in [[Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)],[Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(0,1),Vector2i(0,2)]]:
		var data := DungeonData.new()
		data.rooms = [Rect2i(0,0,3,3)]
		data.room_elevations = [1]
		for cell: Vector2i in cells: data.set_tile(cell,DungeonData.TileType.FLOOR,1)
		var sections := EnvironmentGeometryPlan.required(data,1.0,true,true,true)
		RockCliffs.prepare(sections)
		assert(sections.size() == 1)
		var record: Dictionary = sections[0]
		for loop: Array in RockCliffs.boundary_loops(record.columns):
			for index in range(loop.size()):
				var next := (index+1)%loop.size()
				assert(loop[index].b == loop[next].a)
				if loop[index].normal == loop[next].normal: continue
				corner_count += 1
				# Both incident faces meet at the same point for every tested
				# rock depth/height, including inward corners of irregular rooms.
				for depth in [-0.03,-0.15,-0.32]:
					for height in [0.2,1.1,2.6]:
						var a := RockCliffs.fold_point(Vector3(index+1,height,depth),index,loop,record)
						var b := RockCliffs.fold_point(Vector3(next,height,depth),next,loop,record)
						assert(a.distance_to(b) < 0.00001)
		var wrapped := RockCliffs.mesh(record,7)
		var old := RockCliffs.mesh(record,7,false,false)
		assert(wrapped.get_meta("wrapped_corners") and not old.get_meta("wrapped_corners"))
		assert(EnvironmentGeometryPlan.same_bounds(wrapped.get_aabb(),old.get_aabb()))
		assert(wrapped.get_faces() == RockCliffs.mesh(record,7).get_faces())
		assert(wrapped.get_faces() != old.get_faces())
	assert(corner_count >= 10)
	TestDungeonFactory.rng.seed = 7
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	var data := TestDungeonFactory.create_test_dungeon()
	assert(renderer.render_dungeon(data))
	renderer.blended_rock_corners_enabled = false
	assert(renderer.render_dungeon(data) and renderer.geometry_diagnostics.validated)
	for visual in renderer.fog_visuals:
		if visual.mesh.mesh.has_meta("wrapped_corners"): assert(not visual.mesh.mesh.get_meta("wrapped_corners"))
	print("PASS: shared rock corner positions at multiple depths/heights, convex/concave loops, determinism, exact bounds and independent rollback")
	quit()
