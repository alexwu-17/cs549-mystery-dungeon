extends SceneTree
## Loading screen: shown while a floor generates (new run and stairs) with the
## floor caption, animates across several frames with forward-only progress,
## ignores restart mid-load, stays up at least loading_minimum_seconds, then
## fades straight to the floor (no title card), and the staged load builds the
## same floor as the one-go render. Headless runs normally skip
## the screen; this test forces it on.
const Helper = preload("res://tests/round_test_helper.gd")

func _initialize() -> void: call_deferred("validate")


## Waits until the loading screen starts fading to the floor, recording each
## frame's progress.
func watch_load(main: Node3D) -> Dictionary:
	var intro: FloorIntroduction = main.floor_introduction
	var screen: LoadingIndicator = intro.loading
	var seen := {"frames": 0, "progress": [], "visible": true}
	for frame in range(2000):
		seen.frames += 1
		seen.progress.append(screen.progress())
		seen.visible = seen.visible and screen.visible
		if not main.loading_floor and not main._loading_screen_active and intro.animation != null and intro.animation.is_valid() and intro.animation.is_running(): break
		await process_frame
	assert(intro.animation != null and intro.animation.is_running(), "loading screen did not reach its fade")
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
	# A new run starts behind the loading screen, captioned with its floor.
	assert(main._loading_screen_active and screen.visible and screen._caption.text == "Floor 1")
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
	check_mist_context(main)
	assert(not main.loading_floor)
	assert((Time.get_ticks_msec() - start_msec) / 1000.0 >= main.loading_minimum_seconds - 0.05)
	# No title card: the loading screen itself fades to the floor.
	var intro: FloorIntroduction = main.floor_introduction
	assert(screen.visible and intro.title.modulate.a == 0.0)
	Helper.complete_introduction(main)
	assert(not screen.visible and not intro.visible and intro.modulate.a == 1.0)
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
	assert(main._loading_screen_active and screen._caption.text == "Floor 2")
	check_load(await watch_load(main))
	check_mist_context(main)
	Helper.complete_introduction(main)
	assert(main.floor_number == 2 and not main.player.transition_locked and not screen.visible)
	# Captions: a floor subtitle is added after the number; the tutorial says so.
	main.floor_number = 5
	assert(main.loading_caption() == "Floor 5 - " + str(main.floor_subtitles[5]))
	main.tutorial_mode = true
	assert(main.loading_caption() == "Tutorial")
	main.tutorial_mode = false
	main.floor_number = 2
	# Without the flag, headless runs load in one go (every other test relies on it).
	main.force_animated_loading = false
	assert(not main._use_animated_loading())
	print("PASS: loading screen covers new runs and stairs with the floor caption (subtitle, tutorial), animates over several frames with forward-only progress, ignores restart mid-load, stays up at least its minimum time, fades straight to the floor without a title card and builds the same floor as the one-go render")
	quit()


func signature(renderer: DungeonRenderer) -> Dictionary:
	var result := {"tiles": renderer.fog_visuals.size(), "foliage": 0, "first": null}
	if renderer.out_of_bounds_scenery == null: return result
	for child in renderer.out_of_bounds_scenery.get_children():
		if child is OutOfBoundsFoliage:
			result.foliage = child.placements.size()
			result.first = child.placements[0] if not child.placements.is_empty() else null
	return result


func check_mist_context(main: Node3D) -> void:
	var atmosphere: SunlightAtmosphere = main.get_node("SunlightAtmosphere")
	var mist: GroundMist = atmosphere.ground_mist
	assert(atmosphere._floor_id == main.dungeon.get_instance_id())
	for tile: Vector2i in main.dungeon.tiles:
		if not main.dungeon.is_walkable(tile): continue
		var baked_height := mist.surface.get_pixelv(tile-mist.bounds.position).r
		assert(is_equal_approx(baked_height,main.dungeon_renderer.get_entity_world_position(tile).y),"Mist used stale floor heights during staged loading")
