extends Node
## Experimental budgeted main-thread construction. Owns at most one hidden future renderer.
## Never changes the live generator's RNG or its diagnostic scratch state.
var main: Node3D
var renderer: DungeonRenderer
var data: DungeonData
var destination := -1
var is_prepared := false
var building := false
var generation := 0
var rng_before: int
var rng_after: int
var settings: Dictionary
var generation_settings: String
var statistics: Dictionary
var longest_stage_ms := 0.0
var prime_ms := 0.0
var budget: RefCounted
var scheduled := false
var _snowfall_enabled := false
var _mood_particle_density := 0.0
signal build_stopped


func eligible() -> bool:
	return main.next_floor_preparation_enabled and not main.tutorial_mode and not main.use_elevation_test and main.benchmark == null and main.game_mode != GameModeConfig.Mode.LIMIT_TESTING and not main.test_start_on_bridge_junction and not GameModeConfig.is_arena(main.game_mode, main.floor_number + 1)


func exports_of(source: Object) -> Dictionary:
	var result := {}
	for property in source.get_property_list():
		if property.usage & PROPERTY_USAGE_EDITOR and property.name != "script":
			result[property.name] = source.get(property.name)
	return result


func config_key() -> String:
	var config: Resource = main.generation_config
	if config == null: config = TestDungeonFactory.get_default_config()
	var values := exports_of(config)
	if config.quality_settings != null: values.quality_settings = exports_of(config.quality_settings)
	return var_to_str(values) + str([main.game_mode, main.tutorial_mode, main.use_elevation_test, main.test_start_on_bridge_junction, main.benchmark != null])


func schedule() -> void:
	if not eligible() or building or is_prepared or scheduled: return
	scheduled = true
	var token := generation
	# Let the newly revealed floor and its GPU uploads settle first.
	await get_tree().create_timer(main.next_floor_preparation_start_delay, true, false, true).timeout
	if token != generation: return
	scheduled = false
	if not eligible() or main.game_over or main.victory: return
	await prepare()


## Synchronous layout + structure planning happens behind the current loading
## screen. These routines are deliberately excluded from gameplay-time batches.
func prime() -> void:
	if not eligible() or building or is_prepared or is_instance_valid(renderer): return
	destination = main.floor_number + 1
	settings = exports_of(main.dungeon_renderer)
	generation_settings = config_key()
	rng_before = TestDungeonFactory.rng.state
	# Factory generation is synchronous: save/restore all mutable static scratch.
	var scratch := [TestDungeonFactory.grid, TestDungeonFactory.room_id_grid, TestDungeonFactory.discovered, TestDungeonFactory.last_statistics, TestDungeonFactory.last_quality_report, TestDungeonFactory.last_quality_attempts, TestDungeonFactory.last_layout_quality]
	var live_rng: RandomNumberGenerator = TestDungeonFactory.rng
	var private_rng := RandomNumberGenerator.new()
	private_rng.state = rng_before
	TestDungeonFactory.rng = private_rng
	var started := Time.get_ticks_usec()
	data = TestDungeonFactory.create_test_dungeon(-1,Vector2i.ZERO,main.generation_config,destination)
	rng_after = private_rng.state
	statistics = TestDungeonFactory.last_statistics.duplicate(true)
	TestDungeonFactory.rng = live_rng
	TestDungeonFactory.grid = scratch[0]
	TestDungeonFactory.room_id_grid = scratch[1]
	TestDungeonFactory.discovered = scratch[2]
	TestDungeonFactory.last_statistics = scratch[3]
	TestDungeonFactory.last_quality_report = scratch[4]
	TestDungeonFactory.last_quality_attempts = scratch[5]
	TestDungeonFactory.last_layout_quality = scratch[6]
	if data == null:
		return
	renderer = DungeonRenderer.new()
	for key in settings: renderer.set(key, settings[key])
	renderer.floor_number = destination
	renderer.hide()
	renderer.process_mode = Node.PROCESS_MODE_DISABLED
	# CanvasLayer visibility does not inherit Node3D visibility.
	_snowfall_enabled = renderer.winter_snowfall_enabled
	renderer.winter_snowfall_enabled = false
	_mood_particle_density = renderer.mood_particle_density
	renderer.mood_particle_density = 0.0
	add_child(renderer)
	var early: Variant = renderer._plan_structure(data, false, false)
	if early != null:
		_release()
		return
	renderer.background_structure_planned = true
	prime_ms = (Time.get_ticks_usec() - started) / 1000.0


func prepare() -> void:
	if not eligible() or building or is_prepared: return
	if not is_instance_valid(renderer): prime()
	if not is_instance_valid(renderer): return
	building = true
	var token := generation
	budget = preload("res://scripts/core/floor_build_budget.gd").new()
	budget.main = main
	budget.slice_usec = int(main.next_floor_preparation_budget_ms * 1000.0)
	budget.rest_frames = main.next_floor_preparation_rest_frames
	renderer.background_build = budget
	await _progress("", 0.0)
	var rendered := await renderer.render_dungeon_staged(data, false, _progress)
	budget.finish_slice()
	longest_stage_ms = budget.max_slice_ms
	building = false
	is_prepared = rendered and token == generation and eligible() and main.floor_number + 1 == destination
	if not is_prepared: _release()
	else:
		renderer.background_build = null
		print("NEXT FLOOR READY: ", destination, " | longest construction slice ms=", snappedf(longest_stage_ms, 0.1), " | stage=", budget.longest_stage, " | slices=", budget.slices)
	build_stopped.emit()


func _progress(_stage: String, _fraction: float) -> void:
	if budget != null:
		await budget.checkpoint(true)
		if not _stage.is_empty(): budget.stage = _stage


func matches(floor_index: int) -> bool:
	return is_prepared and main.next_floor_preparation_enabled and destination == floor_index and TestDungeonFactory.rng.state == rng_before and settings == exports_of(main.dungeon_renderer) and generation_settings == config_key()


func take(floor_index: int) -> Dictionary:
	if not matches(floor_index):
		cancel()
		return {}
	TestDungeonFactory.rng.state = rng_after
	TestDungeonFactory.last_statistics = statistics
	var result := {"data": data, "renderer": renderer}
	renderer.winter_snowfall_enabled = _snowfall_enabled
	renderer.mood_particle_density = _mood_particle_density
	renderer = null
	data = null
	is_prepared = false
	destination = -1
	return result


func cancel() -> void:
	generation += 1
	scheduled = false
	if budget != null: budget.cancelled = true
	is_prepared = false
	# Suspended builders stop at their next checkpoint before nodes are freed.
	if not building: _release()


func _release() -> void:
	if is_instance_valid(renderer): renderer.queue_free()
	renderer = null
	data = null
	destination = -1
	budget = null
