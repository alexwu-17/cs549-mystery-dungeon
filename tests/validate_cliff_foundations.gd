extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")

func _initialize() -> void: call_deferred("validate")

func validate() -> void:
	var renderer := DungeonRenderer.new()
	renderer.procedural_rock_cliffs_enabled = false
	renderer.open_field_environment_enabled = false # Owns the earlier cliff/buffer mode.
	root.add_child(renderer)
	var bridges := 0
	var corners := 0
	var ramps := 0
	var pockets := 0
	for seed_value in [4, 17, 7]:
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon()
		data.update_fog(data.player_spawn)
		var before := Snapshots.snapshot(data)
		var reachable := TestDungeonFactory.reachable_tiles(data)
		var state: int = TestDungeonFactory.rng.state
		for floor_value in [1, 3]:
			renderer.floor_number = floor_value
			assert(renderer.render_dungeon(data))
			assert(renderer.geometry_diagnostics.validated and not renderer.geometry_diagnostics.fallback)
			assert(renderer.geometry_plan.options.cliffs)
			assert(renderer.floor_season() == (OutOfBoundsFoliage.Season.SUMMER_SPRING if floor_value == 1 else OutOfBoundsFoliage.Season.WINTER))
			for record in renderer.geometry_plan.elements:
				assert(record.purpose != EnvironmentGeometryPlan.TERRACE)
				if record.purpose in CliffFoundation.PURPOSES:
					assert(record.has("cliff_offsets"))
					if record.purpose == EnvironmentGeometryPlan.WALKWAY:
						assert(is_equal_approx(record.bounds.size.y, DungeonData.ELEVATION_HEIGHT))
						assert(not EnvironmentGeometryPlan.any_bridge_tile(data, record.cell))
			for tile: Vector2i in data.tiles:
				if data.get_tile(tile) == DungeonData.TileType.RAMP: ramps += 1
				if EnvironmentGeometryPlan.bridge_tile(data, tile): bridges += 1
				if EnvironmentGeometryPlan.bridge_corner_tile(data, tile): corners += 1
				if not data.is_walkable(tile): continue
				for y in range(-1, 2):
					for x in range(-1, 2):
						var cell := tile + Vector2i(x, y)
						assert(renderer.terrain_kept.has(cell) or not data.map_bounds.has_point(cell))
			for y in range(data.map_bounds.position.y, data.map_bounds.end.y):
				for x in range(data.map_bounds.position.x, data.map_bounds.end.x):
					var cell := Vector2i(x, y)
					if not renderer.terrain_kept.has(cell):
						pockets += 1
						assert(renderer.is_terrain_owned_cell(data, cell))
			var foliage: OutOfBoundsFoliage
			for child in renderer.out_of_bounds_scenery.get_children():
				if child is OutOfBoundsFoliage: foliage = child
			assert(foliage != null and not foliage.placements.is_empty())
			for placement in foliage.placements:
				assert(renderer.out_of_bounds_scenery.map_distance(placement[2].origin.x, placement[2].origin.z) >= OutOfBoundsFoliage.NEAR - 0.01)
			assert(before == Snapshots.snapshot(data) and state == TestDungeonFactory.rng.state)
			assert(reachable == TestDungeonFactory.reachable_tiles(data))
	# Stone corridor fallback keeps full support when bridges are disabled.
	renderer.upper_corridor_bridges_enabled = false
	assert(renderer.render_dungeon(renderer.dungeon_data))
	for record in renderer.geometry_plan.elements:
		if record.purpose == EnvironmentGeometryPlan.WALKWAY:
			assert(is_equal_approx(record.bounds.size.y, DungeonData.ELEVATION_HEIGHT))
	assert(bridges > 0 and corners > 0 and ramps > 0 and pockets > 0)
	print("PASS: cliff foundations, summer/winter pockets, bridges/corners/ramps, unchanged topology and RNG")
	quit()
