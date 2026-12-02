extends SceneTree
class TimedFoliage extends OutOfBoundsFoliage:
	var timings: Dictionary = {}
	func _scatter(scenery: OutOfBoundsScenery, cell: float, salt: int, rule: Callable, maximum_roll: float = 1.0) -> void:
		var started := Time.get_ticks_usec()
		super(scenery, cell, salt, rule, maximum_roll)
		var key := "scatter_%s" % cell
		timings[key] = timings.get(key, 0.0) + (Time.get_ticks_usec() - started) / 1000.0
	func _mesh(model: String) -> Mesh:
		if _meshes.has(model): return super(model)
		var started := Time.get_ticks_usec()
		var mesh := super(model)
		timings.meshes = timings.get("meshes", 0.0) + (Time.get_ticks_usec() - started) / 1000.0
		return mesh
## Isolates CPU floor construction with the Demo renderer's authored settings.
## Run headless for CPU costs, or windowed for costs including render submission.
func _initialize() -> void: call_deferred("run")

func run() -> void:
	var scene: Node = load("res://scenes/main/demo_main.tscn").instantiate()
	var renderer: DungeonRenderer = scene.get_node("DungeonRenderer")
	scene.remove_child(renderer)
	scene.free()
	root.add_child(renderer)
	var results: Array = []
	for floor_index in range(4):
		TestDungeonFactory.rng.seed = 5492026 + floor_index % 2
		var row := {"floor": floor_index + 1}
		var started := Time.get_ticks_usec()
		var data := TestDungeonFactory.create_test_dungeon()
		row.generation_ms = elapsed(started)
		renderer.floor_number = floor_index + 1
		started = Time.get_ticks_usec()
		var early: Variant = renderer._render_structure(data, false, false)
		assert(early == null)
		row.structure_ms = elapsed(started)
		started = Time.get_ticks_usec()
		assert(renderer._render_cave_background(data))
		row.background_ms = elapsed(started)
		started = Time.get_ticks_usec()
		assert(renderer._render_out_of_bounds_terrain(data))
		row.terrain_ms = elapsed(started)
		started = Time.get_ticks_usec()
		renderer._render_stones(data)
		row.stones_ms = elapsed(started)
		started = Time.get_ticks_usec()
		var foliage := TimedFoliage.new()
		renderer.out_of_bounds_scenery.add_child(foliage)
		if renderer.floor_season() != OutOfBoundsFoliage.Season.NONE:
			await foliage.populate(renderer.out_of_bounds_scenery, renderer._foliage_seed(data), renderer.floor_season(), renderer._foliage_settings())
		row.foliage_ms = elapsed(started)
		row.foliage_breakdown = foliage.timings
		row.foliage_count = foliage.placements.size() if foliage != null else 0
		row.placement_hash = hash(foliage.placements)
		row.counts = foliage.counts.duplicate()
		started = Time.get_ticks_usec()
		renderer._render_finish_out_of_bounds()
		renderer._render_finish()
		row.finish_ms = elapsed(started)
		started = Time.get_ticks_usec()
		await process_frame
		await process_frame
		row.two_frames_ms = elapsed(started)
		results.append(row)
		print("FLOOR_PROFILE: ", JSON.stringify(row))
	var output := FileAccess.open("res://.godot/floor_loading_profile.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(results, "\t"))
	renderer.free()
	print("PASS: floor construction profile completed")
	quit()

func elapsed(started: int) -> float:
	return (Time.get_ticks_usec() - started) / 1000.0
