extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")

func _initialize() -> void: call_deferred("validate")

func validate() -> void:
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	var bridges := 0
	for seed_value in [4, 7]:
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon()
		data.update_fog(data.player_spawn)
		var before := Snapshots.snapshot(data)
		var reachable := TestDungeonFactory.reachable_tiles(data)
		var state: int = TestDungeonFactory.rng.state
		for floor_value in [1, 3]:
			renderer.floor_number = floor_value
			assert(renderer.render_dungeon(data))
			assert(renderer.open_field_environment_active and renderer.geometry_diagnostics.validated)
			assert(not renderer.geometry_diagnostics.fallback)
			assert(renderer.cave_background.records.is_empty() and renderer.terrain_fill_cells.is_empty())
			for visual in renderer.fog_visuals: assert(not visual.wall)
			for record in renderer.geometry_plan.elements:
				assert(record.purpose not in [EnvironmentGeometryPlan.BOUNDARY, EnvironmentGeometryPlan.TERRACE])
			for tile: Vector2i in data.tiles:
				if not EnvironmentGeometryPlan.any_bridge_tile(data, tile): continue
				bridges += 1
				assert(not renderer.terrain_kept.has(tile))
				assert(renderer.is_terrain_owned_cell(data, tile))
				assert(renderer.out_of_bounds_scenery.foliage_distance(tile.x, tile.y) == 0.0)
			var scenery := renderer.out_of_bounds_scenery
			assert(scenery.ground_level < 0.0 and scenery.south_cut > scenery.map_rect.end.y)
			# Open-field terrain is an unbroken heightfield, even below solid
			# islands, narrow corridors and bridge footprints. No tucked trenches.
			for drawn in scenery._quad_drawn: assert(drawn == 1)
			assert(scenery._heights == scenery._surface_heights)
			for tile: Vector2i in data.tiles:
				if not data.is_walkable(tile): continue
				if renderer.terrain_kept.has(tile):
					assert(scenery.height_at(tile.x, tile.y) <= 0.105)
					if scenery._lower_tiles.has(tile):
						assert(is_equal_approx(scenery.height_at(tile.x, tile.y), scenery.field_shoulder_height))
				elif EnvironmentGeometryPlan.any_bridge_tile(data, tile):
					# Terrain and foliage masks must be distinct, not aliased.
					assert(scenery.map_distance(tile.x, tile.y) > 0.0)
				var column := roundi((tile.x - scenery.region.position.x) / scenery.SPACING)
				var row := roundi((tile.y - scenery.region.position.y) / scenery.SPACING)
				assert(is_equal_approx(scenery._grid_height(column, row), scenery.height_at(tile.x, tile.y)))
			for tile: Vector2i in data.tiles:
				if scenery._lower_tiles.has(tile):
					assert(is_equal_approx(scenery.height_at(tile.x, tile.y), scenery.field_shoulder_height))
			for child in scenery.get_children():
				if not child is OutOfBoundsFoliage: continue
				assert(not child.placements.is_empty())
				var cliff_indices: Dictionary = {}
				for entry in child.cliff_placements: cliff_indices[entry.placement_index] = true
				for index in range(child.placements.size()):
					if cliff_indices.has(index): continue
					var placement: Array = child.placements[index]
					var p: Vector3 = placement[2].origin
					assert(scenery.foliage_distance(p.x, p.z) >= OutOfBoundsFoliage.NEAR - 0.01)
			assert(before == Snapshots.snapshot(data) and state == TestDungeonFactory.rng.state)
			assert(reachable == TestDungeonFactory.reachable_tiles(data))
	assert(bridges > 0)
	# Disabling the feature restores walls, cave underlays and the bridge buffer.
	var data := renderer.dungeon_data
	renderer.open_field_environment_enabled = false
	assert(renderer.render_dungeon(data))
	assert(not renderer.open_field_environment_active and not renderer.cave_background.records.is_empty())
	var walls := 0
	for visual in renderer.fog_visuals:
		if visual.wall: walls += 1
	assert(walls > 0)
	for tile: Vector2i in data.tiles:
		if EnvironmentGeometryPlan.any_bridge_tile(data, tile): assert(renderer.terrain_kept.has(tile))
	# Arena/fixture rendering stays exempt even with the setting enabled.
	renderer.open_field_environment_enabled = true
	assert(renderer.render_dungeon(data, true))
	assert(not renderer.open_field_environment_active)
	# Completely flat layouts have no cave underlays to trigger terrain creation.
	var flat := DungeonData.new()
	flat.map_bounds = Rect2i(0, 0, 12, 12)
	flat.rooms = [Rect2i(3, 3, 4, 4)]
	flat.room_elevations = [0]
	for y in range(3, 7):
		for x in range(3, 7): flat.set_tile(Vector2i(x, y), DungeonData.TileType.FLOOR, 0)
	flat.player_spawn = Vector2i(4, 4)
	flat.update_fog(flat.player_spawn)
	assert(renderer.render_dungeon(flat) and renderer.open_field_environment_active)
	assert(is_instance_valid(renderer.out_of_bounds_scenery))
	for visual in renderer.fog_visuals: assert(not visual.wall)
	# A short visible bank surrounds the outside edge of the flat room.
	# Its top meets the floor underside; its foot is substantially lower.
	var scenery := renderer.out_of_bounds_scenery
	var edge := scenery.height_at(6.5, 4.0)
	var middle := scenery.height_at(6.5 + renderer.open_field_bank_width * 0.5, 4.0)
	var foot := scenery.height_at(6.5 + renderer.open_field_bank_width, 4.0)
	assert(is_equal_approx(edge, 0.105))
	# The bank now reaches the stone top and slightly overlaps the outside
	# tile rim, while the centre and shared interior edges stay exposed.
	assert(scenery.height_at(6.4, 4.0) > scenery.field_shoulder_height + 0.03)
	assert(is_equal_approx(scenery.height_at(6.0, 4.0), scenery.field_shoulder_height))
	assert(edge - middle > 0.2 and middle > foot and edge - foot > 0.55)
	print("PASS: open fields in summer/winter, no lower walls or bridge underlays, foliage clearance, rollback, fixture exemption, topology and RNG")
	quit()
