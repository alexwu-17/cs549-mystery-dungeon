extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")
func _initialize() -> void: call_deferred("validate")
func foliage(renderer: DungeonRenderer) -> OutOfBoundsFoliage:
	for child in renderer.out_of_bounds_scenery.get_children():
		if child is OutOfBoundsFoliage: return child
	return null
func validate() -> void:
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	TestDungeonFactory.rng.seed = 7
	var data := TestDungeonFactory.create_test_dungeon()
	var snapshot := Snapshots.snapshot(data)
	var state: int = TestDungeonFactory.rng.state
	for floor_value in [1,2]:
		renderer.floor_number = floor_value
		assert(renderer.stair_moss_active())
	renderer.floor_number = 3
	assert(not renderer.stair_moss_active())
	var original := StairStoneVisuals.mesh(3)
	var mossy := StairStoneVisuals.mesh(3,true,true)
	assert(mossy == StairStoneVisuals.mesh(3,true,true))
	for surface in range(2):
		var a := original.surface_get_arrays(surface)
		var b := mossy.surface_get_arrays(surface)
		assert(a[Mesh.ARRAY_VERTEX] == b[Mesh.ARRAY_VERTEX])
		for index in range(a[Mesh.ARRAY_NORMAL].size()):
			assert(a[Mesh.ARRAY_NORMAL][index].distance_to(b[Mesh.ARRAY_NORMAL][index]) < 0.0002)
		if surface == 0: assert(a[Mesh.ARRAY_COLOR] == b[Mesh.ARRAY_COLOR])
		else:
			assert(a[Mesh.ARRAY_COLOR] != b[Mesh.ARRAY_COLOR])
			for index in range(a[Mesh.ARRAY_COLOR].size()):
				assert(a[Mesh.ARRAY_COLOR][index].a == b[Mesh.ARRAY_COLOR][index].a)
	var baseline_placements: Array = []
	for floor_value in [1,3]:
		renderer.floor_number = floor_value
		var baseline_heights: Array[float] = []
		var positions: Array[Vector2] = []
		var walk_heights: Array[float] = []
		for enabled in [false,true,false]:
			renderer.stair_nature_enabled = enabled
			assert(renderer.render_dungeon(data))
			var scenery := renderer.out_of_bounds_scenery
			var plants := foliage(renderer)
			if positions.is_empty():
				for tile: Vector2i in data.ramp_tiles:
					var segment: Dictionary = data.ramp_segments[data.ramp_tiles[tile].segment]
					var axis: Vector2i = segment.direction
					var normal := Vector2(-axis.y,axis.x)
					for side in [-1.0,1.0]:
						for distance in [0.52,0.7,0.9,1.3]: positions.append(Vector2(tile)+normal*side*distance)
			var current_walk: Array[float] = []
			for tile: Vector2i in data.tiles:
				if data.is_walkable(tile): current_walk.append(scenery.height_at(tile.x,tile.y))
			if walk_heights.is_empty(): walk_heights = current_walk
			else: assert(walk_heights == current_walk,"Snow bank changed ground beneath a walkable tile")
			var heights: Array[float] = []
			for point in positions: heights.append(scenery.height_at(point.x,point.y))
			if baseline_heights.is_empty():
				baseline_heights = heights
				baseline_placements = plants.placements.duplicate(true)
			if floor_value == 1:
				assert(heights == baseline_heights)
				if enabled:
					assert(plants.stair_placements.size() > 0 and renderer.stair_moss_active())
					assert(plants.placements.slice(0,baseline_placements.size()) == baseline_placements)
					for plant in plants.stair_placements:
						var p: Vector3 = plant.position
						assert(not data.is_walkable(Vector2i(floori(p.x+0.5),floori(p.z+0.5))))
				else: assert(plants.stair_placements.is_empty() and not renderer.stair_moss_active())
			else:
				assert(not renderer.stair_moss_active() and plants.stair_placements.is_empty())
				if enabled:
					var changed := 0
					var levels: Dictionary = {}
					for index in range(heights.size()):
						var delta := heights[index]-baseline_heights[index]
						assert(delta >= -0.00001 and delta <= 0.201)
						if delta > 0.01:
							changed += 1
							levels[roundi(delta*100)] = true
					assert(changed > 0 and levels.size() > 2,"Snow banks should be small and irregular")
				else:
					assert(heights == baseline_heights)
					assert(plants.placements == baseline_placements)
			assert(snapshot == Snapshots.snapshot(data) and state == TestDungeonFactory.rng.state)
			print("STAIR NATURE floor=",floor_value," enabled=",enabled," edges=",scenery.stair_base_edges.size()," flora=",plants.stair_placements.size())
	renderer.free()
	print("PASS: seasonal stair nature, moss colors only, plants clear of steps, small varied snow banks, rollback and unchanged dungeon/RNG")
	quit()
