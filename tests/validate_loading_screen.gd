extends SceneTree
## Loading screen: shown while a floor generates (new run and stairs), animates
## across several frames with forward-only progress, ignores restart mid-load,
## stays up at least loading_minimum_seconds, hides afterwards, and the staged
## load builds the same floor as the one-go render. Headless runs normally skip
## the screen; this test forces it on.
const Helper = preload("res://tests/round_test_helper.gd")

func _initialize() -> void: call_deferred("validate")


## Waits for the loading screen to finish, recording each frame's progress.
func watch_load(main: Node3D) -> Dictionary:
	var screen: LoadingIndicator = main.floor_introduction.loading
	var seen := {"frames": 0, "progress": [], "visible": true}
	for frame in range(2000):
		if not main._loading_screen_active: break
		seen.frames += 1
		seen.progress.append(screen.progress())
		seen.visible = seen.visible and screen.visible
		await process_frame
	assert(not main._loading_screen_active, "loading screen did not finish")
	return seen


func check_load(seen: Dictionary) -> void:
	# Several frames drawn while loading (generation, geometry, terrain, stones,
	# foliage passes), the screen visible throughout and the bar only moving on.
	assert(seen.frames >= 6 and seen.visible)
	var previous := -1.0
	for value: float in seen.progress:
		assert(value >= previous)
		previous = value
	assert(is_equal_approx(seen.progress[-1], 1.0))


func validate() -> void:
	TestDungeonFactory.rng.seed = 7
	var main = load("res://scenes/main/no_enemies_spawn.tscn").instantiate()
	main.force_animated_loading = true
	main.loading_minimum_seconds = 0.5
	root.add_child(main)
	var screen: LoadingIndicator = main.floor_introduction.loading
	# A new run starts behind the loading screen.
	assert(main._loading_screen_active and screen.visible)
	await process_frame
	# Restart mid-load is ignored (it would start a second load on this one).
	var restart := InputEventAction.new()
	restart.action = &"restart"
	restart.pressed = true
	var token: int = main.transition_generation
	main._unhandled_input(restart)
	assert(main.transition_generation == token and main._loading_screen_active)
	var start_msec := Time.get_ticks_msec()
	check_load(await watch_load(main))
	assert(not screen.visible and not main.loading_floor)
	assert((Time.get_ticks_msec() - start_msec) / 1000.0 >= main.loading_minimum_seconds - 0.05)
	Helper.complete_introduction(main)
	assert(not main.player.transition_locked and main.floor_number == 1)
	# The staged load built the same floor as a one-go render of that layout.
	var renderer: DungeonRenderer = main.dungeon_renderer
	var staged := signature(renderer)
	assert(staged.foliage > 0)
	assert(renderer.render_dungeon(main.dungeon) and signature(renderer) == staged)
	# Going down the stairs uses the loading screen as well.
	main._begin_floor_introduction(true)
	for frame in range(200):
		if main._loading_screen_active: break
		await process_frame
	assert(main._loading_screen_active)
	check_load(await watch_load(main))
	Helper.complete_introduction(main)
	assert(main.floor_number == 2 and not main.player.transition_locked and not screen.visible)
	# Without the flag, headless runs load in one go (every other test relies on it).
	main.force_animated_loading = false
	assert(not main._use_animated_loading())
	print("PASS: loading screen covers new runs and stairs, animates over several frames with forward-only progress, ignores restart mid-load, stays up at least its minimum time, hides afterwards and builds the same floor as the one-go render")
	quit()


func signature(renderer: DungeonRenderer) -> Dictionary:
	var result := {"tiles": renderer.fog_visuals.size(), "foliage": 0, "first": null}
	if renderer.out_of_bounds_scenery == null: return result
	for child in renderer.out_of_bounds_scenery.get_children():
		if child is OutOfBoundsFoliage:
			result.foliage = child.placements.size()
			result.first = child.placements[0] if not child.placements.is_empty() else null
	return result
