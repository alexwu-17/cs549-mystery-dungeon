extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")
func _initialize() -> void: call_deferred("validate")
func validate() -> void:
	TestDungeonFactory.rng.seed = 7
	var data := TestDungeonFactory.create_test_dungeon()
	data.update_fog(data.player_spawn)
	var before := Snapshots.snapshot(data)
	var state: int = TestDungeonFactory.rng.state
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	assert(renderer.render_dungeon(data) and renderer.geometry_diagnostics.validated)
	assert(renderer.out_of_bounds_scenery.summer_cliff_banks)
	var samples: Array = []
	for edge in renderer.out_of_bounds_scenery.cliff_base_edges:
		var point := Vector2(edge[0])+Vector2(edge[1])*0.75
		samples.append([point,renderer.out_of_bounds_scenery.height_at(point.x,point.y)])
	var triangles := 0
	var green := 0
	for record in renderer.geometry_plan.elements:
		if not record.has("columns"): continue
		var bare := RockCliffs.mesh(record,renderer.floor_visual_seed)
		var moss := RockCliffs.mesh(record,renderer.floor_visual_seed,true)
		assert(moss.get_surface_count() == 1 and moss.get_meta("mossy_base"))
		assert(moss.get_faces().size() > bare.get_faces().size())
		assert(EnvironmentGeometryPlan.same_bounds(moss.get_aabb(),bare.get_aabb()))
		var arrays := moss.surface_get_arrays(0)
		assert(arrays[Mesh.ARRAY_VERTEX] == RockCliffs.mesh(record,renderer.floor_visual_seed,true).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in range(verts.size()):
			if colors[i].g-colors[i].r > 0.04:
				green += 1
				assert(verts[i].y+record.bounds.size.y*0.5 < 1.8)
		triangles += moss.get_faces().size()/3
	assert(green > 100)
	renderer.summer_cliff_banks_enabled = false
	renderer.mossy_cliff_bases_enabled = false
	assert(renderer.render_dungeon(data))
	for sample in samples:
		assert(sample[1]-renderer.out_of_bounds_scenery.height_at(sample[0].x,sample[0].y) > 0.1)
	for visual in renderer.fog_visuals:
		if visual.mesh.mesh.has_meta("mossy_base"): assert(not visual.mesh.mesh.get_meta("mossy_base"))
	renderer.floor_number = 3
	renderer.mossy_cliff_bases_enabled = true
	assert(renderer.render_dungeon(data) and renderer.out_of_bounds_scenery.winter_cliff_drifts)
	for visual in renderer.fog_visuals:
		assert(not visual.mesh.mesh.has_meta("snow_caps"))
		if visual.mesh.mesh.has_meta("mossy_base"): assert(not visual.mesh.mesh.get_meta("mossy_base"))
	assert(before == Snapshots.snapshot(data) and TestDungeonFactory.rng.state == state)
	print("PASS: summer cliff banks and rough moss geometry; triangles=",triangles," green vertices=",green,"; deterministic, bounded, confined to lower rocks, independent rollback; winter retains base snow only")
	quit()
