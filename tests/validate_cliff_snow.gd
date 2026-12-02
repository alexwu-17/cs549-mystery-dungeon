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
	renderer.floor_number = 3
	assert(renderer.render_dungeon(data) and renderer.geometry_diagnostics.validated)
	var scenery := renderer.out_of_bounds_scenery
	assert(scenery.winter_cliff_drifts)
	var samples: Array = []
	for edge in scenery.cliff_base_edges:
		var cell: Vector2i = edge[0]
		var direction: Vector2i = edge[1]
		var point := Vector2(cell)+Vector2(direction)*0.75
		assert(scenery._cliff_snow_drift(point.x,point.y) > 0.1)
		samples.append([point,scenery.height_at(point.x,point.y)])
	assert(not samples.is_empty())
	for visual in renderer.fog_visuals:
		assert(not visual.mesh.mesh.has_meta("snow_caps"))
		if not visual.get("plan_id", "").is_empty(): assert(visual.mesh.mesh.get_surface_count() == 1)
	assert(renderer.render_dungeon(data))
	for sample in samples:
		assert(is_equal_approx(sample[1],renderer.out_of_bounds_scenery.height_at(sample[0].x,sample[0].y)))
	renderer.winter_cliff_snow_enabled = false
	assert(renderer.render_dungeon(data))
	assert(not renderer.out_of_bounds_scenery.winter_cliff_drifts)
	for sample in samples:
		assert(sample[1]-renderer.out_of_bounds_scenery.height_at(sample[0].x,sample[0].y) > 0.1)
	for visual in renderer.fog_visuals: assert(not visual.mesh.mesh.has_meta("snow_caps"))
	renderer.winter_cliff_snow_enabled = true
	renderer.floor_number = 1
	assert(renderer.render_dungeon(data))
	assert(not renderer.out_of_bounds_scenery.winter_cliff_drifts)
	for visual in renderer.fog_visuals: assert(not visual.mesh.mesh.has_meta("snow_caps"))
	assert(before == Snapshots.snapshot(data) and TestDungeonFactory.rng.state == state)
	print("PASS: winter base drifts retained, individual rock snow caps absent, deterministic, seasonal rollback and unchanged data/RNG")
	quit()
